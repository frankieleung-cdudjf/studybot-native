package com.tifen.chem.gl3d

import android.content.Context
import android.graphics.Bitmap
import android.opengl.EGL14
import android.opengl.EGLConfig as Egl14Config
import android.opengl.GLES30
import android.graphics.Outline
import android.graphics.PointF
import android.opengl.GLSurfaceView
import android.view.MotionEvent
import android.view.View
import android.view.Choreographer
import android.view.ViewOutlineProvider
import android.util.Log
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import com.tifen.chem.AppSettings
import com.tifen.chem.Vec3
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import javax.microedition.khronos.egl.EGL10
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.egl.EGLDisplay
import javax.microedition.khronos.opengles.GL10
import kotlin.math.hypot

/** MSAA EGL 配置选择器：按画质预设选采样数（省电 0/均衡 2/精细 4），不可用逐级回退 */
class MsaaConfigChooser(
    private val preferredSamples: Int = AppSettings.effectivePreset().msaaSamples
) : GLSurfaceView.EGLConfigChooser {
    override fun chooseConfig(egl: EGL10, display: EGLDisplay): EGLConfig {
        // 逐级降级：MSAA -> 无 MSAA -> 深度 16 -> 无 alpha 要求。
        // 旧版只有前两级且失败直接抛异常（GL 线程未捕获 = 闪退）；
        // 部分 vivo/联发科驱动对 alpha8+depth24+MSAA 组合挑剔，必须有兜底。
        val attempts = ArrayList<IntArray>()
        for (samples in intArrayOf(preferredSamples, 2, 0).distinct()) {
            attempts.add(intArrayOf(samples, 24, 8))
        }
        attempts.add(intArrayOf(0, 16, 8))
        attempts.add(intArrayOf(0, 16, 0))
        attempts.add(intArrayOf(0, 0, 0))
        for ((samples, depth, alpha) in attempts) {
            val attribs = intArrayOf(
                EGL10.EGL_RED_SIZE, 8, EGL10.EGL_GREEN_SIZE, 8,
                EGL10.EGL_BLUE_SIZE, 8, EGL10.EGL_ALPHA_SIZE, alpha,
                EGL10.EGL_DEPTH_SIZE, depth, EGL10.EGL_STENCIL_SIZE, 0,
                EGL10.EGL_RENDERABLE_TYPE, 0x40, // EGL_OPENGL_ES3_BIT
                EGL10.EGL_SAMPLE_BUFFERS, if (samples > 0) 1 else 0,
                EGL10.EGL_SAMPLES, samples,
                EGL10.EGL_NONE
            )
            val configs = arrayOfNulls<EGLConfig>(1)
            val num = IntArray(1)
            val ok = try {
                egl.eglChooseConfig(display, attribs, configs, 1, num)
            } catch (t: Throwable) { false }
            if (ok && num[0] > 0 && configs[0] != null) {
                Log.i("ChemGl3D", "EGL config samples=$samples depth=$depth alpha=$alpha")
                return configs[0]!!
            }
        }
        throw IllegalStateException("No EGL config available")
    }
}


/**
 * 带手势的 GLSurfaceView：单指旋转、双指捏合缩放、双指拖动平移、轻点回调。
 * 触摸在 View 层处理（Compose pointerInput 收不到 SurfaceView 的触摸事件），
 * 并禁止父级 LazyColumn 拦截拖动。
 */
class GlSurfaceView(context: Context) : GLSurfaceView(context) {
    /** 渲染分辨率缩放（画质预设）：表面按比例缩小，系统放大显示，大幅降填充率发热 */
    var renderScale: Float = AppSettings.effectivePreset().renderScale
    private var lastFixedW = 0
    private var lastFixedH = 0

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        if (w <= 0 || h <= 0) return
        val fw = maxOf(1, (w * renderScale).toInt())
        val fh = maxOf(1, (h * renderScale).toInt())
        if (fw != lastFixedW || fh != lastFixedH) {
            lastFixedW = fw; lastFixedH = fh
            holder.setFixedSize(fw, fh)
        }
    }

    var onRotate: ((Float, Float) -> Unit)? = null
    var onZoom: ((Float) -> Unit)? = null
    var onPan: ((Float, Float) -> Unit)? = null
    var onTap: ((Offset) -> Unit)? = null

    private val pointers = HashMap<Int, PointF>()
    private var downTime = 0L
    private var totalMove = 0f
    private var maxPointers = 0

    private var lastTouchRenderNs = 0L
    private var interceptClaimed = false
    // 安卓手势规范（线 A 落实 Victoria 新要求）：不设置
    // systemGestureExclusionRects，屏幕边缘的系统返回手势（OriginOS/
    // 手势导航）永远优先于 3D 旋转；画面内部拖动才旋转。父级滚动
    // （LazyColumn）用触摸阈值裁决：移动超过系统 touchSlop 才声明
    // 拦截，轻点/微动不劫持页面滚动。
    private val touchSlopPx = android.view.ViewConfiguration.get(context).scaledTouchSlop
    override fun onTouchEvent(event: MotionEvent): Boolean {
        // 交互补帧但节流到约 60fps：高报点率触摸（240Hz）旧版逐事件
        // requestRender 绕过帧率上限，是发烫/驱动过载来源之一。
        if (event.actionMasked == MotionEvent.ACTION_MOVE) {
            val now = System.nanoTime()
            if (now - lastTouchRenderNs >= 16_000_000L) {
                lastTouchRenderNs = now
                requestRender()
            }
        }
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                interceptClaimed = false
                pointers.clear()
                pointers[event.getPointerId(0)] = PointF(event.x, event.y)
                downTime = event.eventTime
                totalMove = 0f
                maxPointers = 1
            }
            MotionEvent.ACTION_POINTER_DOWN -> {
                if (!interceptClaimed) {
                    interceptClaimed = true
                    parent?.requestDisallowInterceptTouchEvent(true)
                }
                val i = event.actionIndex
                pointers[event.getPointerId(i)] = PointF(event.getX(i), event.getY(i))
                maxPointers = maxOf(maxPointers, pointers.size)
            }
            MotionEvent.ACTION_MOVE -> {
                val current = HashMap<Int, PointF>()
                for (i in 0 until event.pointerCount) {
                    current[event.getPointerId(i)] = PointF(event.getX(i), event.getY(i))
                }
                if (current.size == 1 && pointers.size == 1) {
                    val id = current.keys.first()
                    val prev = pointers[id]
                    val cur = current[id]
                    if (prev != null && cur != null) {
                        val dx = cur.x - prev.x
                        val dy = cur.y - prev.y
                        totalMove += hypot(dx, dy)
                        if (!interceptClaimed && totalMove > touchSlopPx) {
                            interceptClaimed = true
                            parent?.requestDisallowInterceptTouchEvent(true)
                        }
                        if (dx != 0f || dy != 0f) onRotate?.invoke(dx, dy)
                    }
                } else if (current.size >= 2 && pointers.size >= 2) {
                    val curList = current.values.take(2)
                    val prevList = pointers.values.take(2)
                    val curCx = (curList[0].x + curList[1].x) / 2
                    val curCy = (curList[0].y + curList[1].y) / 2
                    val prevCx = (prevList[0].x + prevList[1].x) / 2
                    val prevCy = (prevList[0].y + prevList[1].y) / 2
                    val curDist = hypot(curList[0].x - curList[1].x, curList[0].y - curList[1].y)
                    val prevDist = hypot(prevList[0].x - prevList[1].x, prevList[0].y - prevList[1].y)
                    totalMove += hypot(curCx - prevCx, curCy - prevCy)
                    if (prevDist > 1f && curDist > 1f) onZoom?.invoke(curDist / prevDist)
                    onPan?.invoke(curCx - prevCx, curCy - prevCy)
                }
                pointers.clear()
                pointers.putAll(current)
            }
            MotionEvent.ACTION_POINTER_UP -> {
                pointers.remove(event.getPointerId(event.actionIndex))
            }
            MotionEvent.ACTION_UP -> {
                if (maxPointers == 1 && totalMove < 28f && event.eventTime - downTime < 400) {
                    onTap?.invoke(Offset(event.x, event.y))
                }
                pointers.clear()
                parent?.requestDisallowInterceptTouchEvent(false)
            }
            MotionEvent.ACTION_CANCEL -> {
                pointers.clear()
                parent?.requestDisallowInterceptTouchEvent(false)
            }
        }
        return true
    }
}

/** GL 失败诊断（用户向短句 + 可定位细节），错误不吞、重试换路径 */
data class GlErrorInfo(
    val stage: String,
    val path: GlRenderPath,
    val userMessage: String,
    val detail: String
)

/** GLSurfaceView 渲染器：Compose 状态经 volatile 字段注入，场景切换在 GL 线程执行 */
class GlSceneRenderer(
    context: Context,
    private val startPath: GlRenderPath = GlRenderPath.FULL
) : GLSurfaceView.Renderer {
    private val appContext = context.applicationContext
    private var engine: GlEngine? = null
    @Volatile var pendingScene: GlScene? = null
    @Volatile var sceneDirty = false
    @Volatile var yaw = 0.55f
    @Volatile var pitch = 0.42f
    @Volatile var distance = 10f
    @Volatile var fitWidth = 0f
    @Volatile var targetX = 0f
    @Volatile var targetY = 0.2f
    @Volatile var targetZ = 0f
    @Volatile var time = 0f
    @Volatile var progress = 0.15f
    @Volatile var amount = 15f
    @Volatile var activeIndex = -1
    @Volatile var showLabels = true
    @Volatile var liquidHex = 0x14B8A6
    @Volatile var heating = false
    @Volatile var playing = false
    /** GL 线程异常回调（主线程投递由宿主处理）：宿主自动换下一级路径重试。 */
    @Volatile var onError: ((GlErrorInfo) -> Unit)? = null
    /** 引擎内部降级/子系统关闭诊断回调（已降级但仍在渲染，明示不悄悄缩水） */
    @Volatile var onDiagnostic: ((String) -> Unit)? = null
    @Volatile var activePath: GlRenderPath = startPath
        private set
    @Volatile private var failed = false
    @Volatile private var glRendererInfo: String = ""

    private fun errorInfo(stage: String, t: Throwable): GlErrorInfo {
        val detail = buildString {
            append("阶段：").append(stage).append(" · 路径：").append(activePath.label)
            if (glRendererInfo.isNotBlank()) append("\n设备：").append(glRendererInfo)
            append("\n").append(t.javaClass.simpleName).append("：")
                .append(t.message ?: "无详细信息")
        }
        Log.e("ChemGl3D", "GL $stage failed path=$activePath $glRendererInfo", t)
        return GlErrorInfo(stage, activePath, t.message ?: t.javaClass.simpleName, detail)
    }

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        try {
            glRendererInfo = listOfNotNull(
                GLES30.glGetString(GLES30.GL_RENDERER),
                GLES30.glGetString(GLES30.GL_VERSION)
            ).joinToString(" · ")
            val e = GlEngine(appContext, startPath)
            e.onDiagnostic = { msg -> onDiagnostic?.invoke(msg) }
            e.init()
            engine = e
            activePath = e.activePath
            failed = false
            sceneDirty = true
        } catch (t: Throwable) {
            // 含 OutOfMemoryError / 极简程序仍编译失败：上报宿主换路径/明示原因
            failed = true
            engine = null
            onError?.invoke(errorInfo("初始化", t))
        }
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        try { engine?.resize(width, height) } catch (t: Throwable) {
            Log.e("ChemGl3D", "GL resize failed", t)
        }
    }

    /** GL 线程释放引擎资源（宿主 dispose 时经 queueEvent 调用） */
    fun release() {
        try { engine?.release() } catch (t: Throwable) {
            Log.w("ChemGl3D", "GL release failed: ${t.message}")
        }
        engine = null
        pendingScene = null
    }

    override fun onDrawFrame(gl: GL10?) {
        if (failed) return
        val e = engine ?: return
        try {
        if (sceneDirty) {
            e.replaceScene(pendingScene)
            sceneDirty = false
        }
        e.camera.yaw = yaw; e.camera.pitch = pitch; e.camera.distance = distance
        e.fitWidth = fitWidth
        e.camera.target = Vec3(targetX, targetY, targetZ)
        e.frame.time = time; e.frame.progress = progress; e.frame.amount = amount
        e.frame.activeIndex = activeIndex; e.frame.showLabels = showLabels
        e.frame.liquidHex = liquidHex; e.frame.heating = heating; e.frame.playing = playing
        e.draw()
        } catch (t: Throwable) {
            failed = true
            onError?.invoke(errorInfo("绘制", t))
        }
    }
}

/**
 * Compose 宿主：真 3D 场景视图（GLSurfaceView + OpenGL ES 3.0）。
 * scene 变化时在 GL 线程换场景；相机/帧参数每帧注入。
 *
 * 失败处理（线 A）：初始化/绘制失败不再整页锁死——自动按
 * 完整 -> 简化 -> 极简逐级换渲染程序重试（真正换路径，非原样重试），
 * 降级原因以提示条明示并可一键恢复完整画质；极简仍失败才显示错误页，
 * 页内给出可诊断原因（阶段/路径/设备/异常）与两个重试入口。
 * 均衡档参数不变（无 MSAA·渲染 80%·阴影 512·粒子 2500·60fps 封顶）；
 * 只有失败降级时才关阴影/环境/粒子，且明示。
 */
@Composable
fun GlSceneView(
    scene: GlScene,
    yaw: Float, pitch: Float, distance: Float, target: Vec3,
    time: Float, progress: Float, amount: Float,
    activeIndex: Int, showLabels: Boolean, liquidHex: Int, heating: Boolean,
    modifier: Modifier = Modifier, fitWidth: Float = 0f,
    onRotate: ((Float, Float) -> Unit)? = null,
    onZoom: ((Float) -> Unit)? = null,
    onPan: ((Float, Float) -> Unit)? = null,
    onTap: ((Offset) -> Unit)? = null
) {
    val context = LocalContext.current
    var glError by remember(scene) { mutableStateOf<GlErrorInfo?>(null) }
    var retryKey by remember(scene) { mutableIntStateOf(0) }
    // 本次会话已确认完整路径不可用时直接从简化起步，避免每个实验先挂一次
    var path by remember(scene) {
        mutableStateOf(
            if (AppSettings.sessionSafeMode) GlRenderPath.SIMPLE else GlRenderPath.FULL
        )
    }
    var notice by remember(scene) { mutableStateOf<String?>(null) }

    if (glError != null) {
        val info = glError!!
        Box(
            modifier.fillMaxSize().background(Color(0xFF031A21)),
            contentAlignment = Alignment.Center
        ) {
            Column(
                Modifier.padding(24.dp).verticalScroll(rememberScrollState()),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text("3D 暂时没能打开", color = Color.White, fontSize = 17.sp,
                    fontWeight = FontWeight.ExtraBold)
                Spacer(Modifier.height(8.dp))
                Text(
                    "已依次尝试完整、简化、极简画质仍失败。下方步骤与解析不受影响，" +
                        "可重试，或先看文字版。",
                    color = Color(0xFFB9D6DE), fontSize = 13.sp, lineHeight = 19.sp
                )
                Spacer(Modifier.height(10.dp))
                Text(
                    info.detail,
                    color = Color(0xFF7FA8B5), fontSize = 11.sp, lineHeight = 16.sp
                )
                Spacer(Modifier.height(16.dp))
                // Material3 原生按钮：安卓涟漪/无障碍语义/大字体自适应，
                // 最小高度 48dp 符合安卓触摸目标规范
                Button(
                    onClick = {
                        glError = null
                        path = GlRenderPath.MINIMAL
                        retryKey++
                    },
                    modifier = Modifier.heightIn(min = 48.dp)
                        .semantics { contentDescription = "以极简画质重试打开 3D" },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color(0xFF14B8A6),
                        contentColor = Color(0xFF04211D)
                    )
                ) {
                    Text("以极简画质重试", fontSize = 14.sp, fontWeight = FontWeight.Bold)
                }
                Spacer(Modifier.height(10.dp))
                OutlinedButton(
                    onClick = {
                        glError = null
                        AppSettings.sessionSafeMode = false
                        path = GlRenderPath.FULL
                        notice = null
                        retryKey++
                    },
                    modifier = Modifier.heightIn(min = 48.dp)
                        .semantics { contentDescription = "恢复完整画质重试打开 3D" }
                ) {
                    Text("恢复完整画质重试", color = Color(0xFFB9D6DE), fontSize = 14.sp)
                }
            }
        }
        return
    }
    // key 分组隔离条件返回后的 slot，避免错误态切换时组合错位
    androidx.compose.runtime.key(retryKey) {
    Box(modifier) {
    val preset = AppSettings.effectivePreset()
    val renderer = remember(preset, retryKey, path) {
        GlSceneRenderer(context, path).also { r ->
            r.onDiagnostic = { msg ->
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    notice = msg
                }
            }
            r.onError = { info ->
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    val next = info.path.next()
                    if (next != null) {
                        // 真正换路径自动重试：换程序/关阴影粒子，而非原样重跑
                        if (info.path == GlRenderPath.FULL) {
                            AppSettings.sessionSafeMode = true
                        }
                        notice = "${info.path.label}打开失败（${info.userMessage}），" +
                            "已自动切换${next.label}重试"
                        path = next
                        retryKey++
                    } else {
                        glError = info
                    }
                }
            }
        }
    }
    val lifecycleOwner = LocalLifecycleOwner.current
    var surfaceView by androidx.compose.runtime.remember(preset, path, retryKey) {
        androidx.compose.runtime.mutableStateOf<GlSurfaceView?>(null)
    }
    var resumed by androidx.compose.runtime.remember {
        androidx.compose.runtime.mutableStateOf(true)
    }

    DisposableEffect(lifecycleOwner, preset, renderer, retryKey) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_PAUSE -> { resumed = false; surfaceView?.onPause() }
                Lifecycle.Event.ON_RESUME -> { resumed = true; surfaceView?.onResume() }
                else -> Unit
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
            // 离开 3D 页：在 GL 线程释放网格/纹理/阴影/程序，防显存叠加闪退
            surfaceView?.queueEvent { renderer.release() }
            surfaceView?.onPause()
        }
    }

    // 帧率上限：WHEN_DIRTY + Choreographer 节流，60fps 封顶（设置/过热
    // 只会更低），替代无上限连续渲染发烫。
    DisposableEffect(surfaceView, resumed, preset, AppSettings.fpsCapOverride,
        AppSettings.lowPowerMode, AppSettings.thermalAutoDegrade) {
        val view = surfaceView
        if (view == null || !resumed) {
            onDispose { }
        } else {
            val choreographer = Choreographer.getInstance()
            var lastFrameNs = 0L
            var stopped = false
            lateinit var callback: Choreographer.FrameCallback
            callback = Choreographer.FrameCallback { frameTimeNs ->
                if (stopped) return@FrameCallback
                val cap = AppSettings.fpsCapWithThermal(context)
                    .coerceIn(10, 60)
                val intervalNs = 1_000_000_000L / cap
                if (frameTimeNs - lastFrameNs >= intervalNs) {
                    lastFrameNs = if (lastFrameNs == 0L) frameTimeNs
                        else frameTimeNs - (frameTimeNs - lastFrameNs) % intervalNs
                    view.requestRender()
                }
                choreographer.postFrameCallback(callback)
            }
            choreographer.postFrameCallback(callback)
            onDispose {
                stopped = true
                choreographer.removeFrameCallback(callback)
            }
        }
    }

    androidx.compose.runtime.key(preset, retryKey, path) {
    AndroidView(
        modifier = Modifier.fillMaxSize(),
        factory = { ctx ->
            GlSurfaceView(ctx).apply {
                val radiusPx = 26f * resources.displayMetrics.density
                outlineProvider = object : ViewOutlineProvider() {
                    override fun getOutline(view: View, outline: Outline) {
                        outline.setRoundRect(0, 0, view.width, view.height, radiusPx)
                    }
                }
                clipToOutline = true
                setEGLContextClientVersion(3)
                setEGLConfigChooser(MsaaConfigChooser(preset.msaaSamples))
                preserveEGLContextOnPause = false
                renderScale = preset.renderScale
                setRenderer(renderer)
                renderMode = GLSurfaceView.RENDERMODE_WHEN_DIRTY
                surfaceView = this
                requestRender()
            }
        },
        update = { view ->
            view.onRotate = onRotate
            view.onZoom = onZoom
            view.onPan = onPan
            view.onTap = onTap
            if (renderer.pendingScene !== scene) {
                renderer.pendingScene = scene
                renderer.sceneDirty = true
            }
            renderer.yaw = yaw; renderer.pitch = pitch; renderer.distance = distance
            renderer.fitWidth = fitWidth
            renderer.targetX = target.x; renderer.targetY = target.y; renderer.targetZ = target.z
            renderer.time = time; renderer.progress = progress; renderer.amount = amount
            renderer.activeIndex = activeIndex; renderer.showLabels = showLabels
            renderer.liquidHex = liquidHex; renderer.heating = heating
            // 不在此 requestRender，避免绕过帧率上限；Choreographer 节流驱动，
            // 触摸交互在 GlSurfaceView.onTouchEvent 中即时补帧。
        }
    )
    }
    // 降级明示条：降了什么、为什么，一眼可见；可恢复完整画质。
    // 不拦截画面手势（仅按钮可点），大字体下可换行不裁切。
    val noticeText = notice
    if (noticeText != null) {
        Column(
            Modifier.align(Alignment.TopCenter)
                .statusBarsPadding()
                .padding(horizontal = 12.dp, vertical = 8.dp)
                .background(Color.Black.copy(alpha = 0.62f), RoundedCornerShape(16.dp))
                .padding(horizontal = 14.dp, vertical = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text(
                noticeText, color = Color(0xFFFDE68A), fontSize = 12.sp,
                lineHeight = 17.sp, fontWeight = FontWeight.Bold
            )
            Text(
                "恢复完整画质",
                color = Color(0xFF5EEAD4), fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.heightIn(min = 32.dp)
                    .clickable {
                        AppSettings.sessionSafeMode = false
                        notice = null
                        path = GlRenderPath.FULL
                        retryKey++
                    }
                    .padding(horizontal = 8.dp, vertical = 6.dp)
                    .semantics { contentDescription = "恢复完整画质并重新加载 3D" }
            )
        }
    }
    }
    }
}

/**
 * 安卓沉浸式全屏对话框（线 A 落实安卓规范）：edge-to-edge 占满屏幕，
 * 隐藏状态栏/导航栏，边缘滑动可临时唤出系统栏（transient bars），
 * 系统返回键/返回手势/预测性返回均走 onDismiss 关闭全屏而非退出页面。
 * 内容自行用 statusBarsPadding/navigationBarsPadding 给悬浮控件留安全区。
 */
@Composable
fun GlFullscreenDialog(onDismiss: () -> Unit, content: @Composable () -> Unit) {
    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(
            usePlatformDefaultWidth = false,
            decorFitsSystemWindows = false
        )
    ) {
        val dialogWindow = (androidx.compose.ui.platform.LocalView.current.parent
            as? androidx.compose.ui.window.DialogWindowProvider)?.window
        DisposableEffect(dialogWindow) {
            val window = dialogWindow
            if (window != null) {
                WindowCompat.setDecorFitsSystemWindows(window, false)
                val controller = WindowInsetsControllerCompat(window, window.decorView)
                controller.systemBarsBehavior =
                    WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                controller.hide(WindowInsetsCompat.Type.systemBars())
            }
            onDispose {
                if (window != null) {
                    WindowInsetsControllerCompat(window, window.decorView)
                        .show(WindowInsetsCompat.Type.systemBars())
                }
            }
        }
        content()
    }
}

/**
 * 离屏渲染（分子列表缩略图）：单线程 EGL pbuffer 上下文复用同一引擎，
 * 渲染一帧真 3D 场景读回 Bitmap，避免列表里塞多个 GLSurfaceView。
 */
object GlOffscreen {
    private val executor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "chem-gl-offscreen").apply { isDaemon = true }
    }
    private var eglDisplay: android.opengl.EGLDisplay? = null
    private var eglContext: android.opengl.EGLContext? = null
    private var eglSurface: android.opengl.EGLSurface? = null
    private var engine: GlEngine? = null
    private var surfaceW = 0
    private var surfaceH = 0

    fun render(
        context: Context, scene: GlScene, camera: GlCamera,
        width: Int = 360, height: Int = 360, time: Float = 1.4f
    ): Bitmap? {
        val future = executor.submit<Bitmap?> {
            try {
                ensureContext(context, width, height)
                val e = engine ?: return@submit null
                e.resize(width, height)
                e.replaceScene(scene)
                e.camera.yaw = camera.yaw; e.camera.pitch = camera.pitch
                e.camera.distance = camera.distance; e.camera.target = camera.target
                e.camera.fovDeg = camera.fovDeg
                e.frame.time = time; e.frame.progress = 0.65f; e.frame.amount = 15f
                e.frame.activeIndex = -1; e.frame.showLabels = false
                e.draw()
                GLES30.glFinish()
                val buffer = ByteBuffer.allocateDirect(width * height * 4)
                    .order(ByteOrder.nativeOrder())
                GLES30.glReadPixels(
                    0, 0, width, height, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, buffer
                )
                buffer.rewind()
                val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                bmp.copyPixelsFromBuffer(buffer)
                // GL 原点在左下，翻转行序
                val flipped = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = android.graphics.Canvas(flipped)
                val matrix = android.graphics.Matrix()
                matrix.postScale(1f, -1f, width / 2f, height / 2f)
                canvas.drawBitmap(bmp, matrix, null)
                bmp.recycle()
                flipped
            } catch (ex: Throwable) {
                Log.e("ChemGl3D", "offscreen render failed, resetting offscreen state", ex)
                // 失败后清掉半初始化的 EGL/引擎状态，下次缩略图从零重试，
                // 不像旧版 engine=null 后每次都直接返回 null 永久锁死
                releaseInternal()
                null
            }
        }
        return try {
            future.get(8, java.util.concurrent.TimeUnit.SECONDS)
        } catch (ex: Throwable) {
            Log.e("ChemGl3D", "offscreen future failed/timeout", ex)
            null
        }
    }

    /** 释放离屏引擎与 EGL 上下文（设置页清理缓存时调用，异步执行）。 */
    fun release() {
        executor.execute { releaseInternal() }
    }

    private fun releaseInternal() {
            try {
                engine?.release()
                engine = null
                if (eglDisplay != null) {
                    EGL14.eglMakeCurrent(
                        eglDisplay, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE,
                        EGL14.EGL_NO_CONTEXT
                    )
                    eglSurface?.let { EGL14.eglDestroySurface(eglDisplay, it) }
                    eglContext?.let { EGL14.eglDestroyContext(eglDisplay, it) }
                    EGL14.eglTerminate(eglDisplay)
                }
            } catch (ex: Throwable) {
                Log.w("ChemGl3D", "offscreen release failed", ex)
            }
            eglDisplay = null; eglContext = null; eglSurface = null
            surfaceW = 0; surfaceH = 0
    }

    private fun ensureContext(context: Context, width: Int, height: Int) {
        if (eglContext != null && surfaceW == width && surfaceH == height) {
            EGL14.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext)
            return
        }
        if (eglContext != null) releaseInternal() // 尺寸变化先释放旧上下文防泄漏
        val display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
        val version = IntArray(2)
        EGL14.eglInitialize(display, version, 0, version, 1)
        // pbuffer 配置逐级降级：depth24 -> depth16 -> 无 alpha，
        // 部分 Mali 驱动对 pbuffer+depth24 组合挑剔，旧版一档失败即全挂
        var config: Egl14Config? = null
        for ((depth, alpha) in listOf(24 to 8, 16 to 8, 16 to 0, 0 to 0)) {
            val configAttribs = intArrayOf(
                EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8,
                EGL14.EGL_BLUE_SIZE, 8, EGL14.EGL_ALPHA_SIZE, alpha,
                EGL14.EGL_DEPTH_SIZE, depth,
                EGL14.EGL_RENDERABLE_TYPE, 0x0040 /* EGL_OPENGL_ES3_BIT_KHR */,
                EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
                EGL14.EGL_NONE
            )
            val configs = arrayOfNulls<Egl14Config>(1)
            val num = IntArray(1)
            if (EGL14.eglChooseConfig(display, configAttribs, 0, configs, 0, 1, num, 0) &&
                num[0] > 0 && configs[0] != null) {
                config = configs[0]
                break
            }
        }
        val chosenConfig = config ?: throw IllegalStateException("no pbuffer config")
        val contextAttribs = intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 3, EGL14.EGL_NONE)
        val ctx = EGL14.eglCreateContext(display, chosenConfig, EGL14.EGL_NO_CONTEXT, contextAttribs, 0)
        val surfaceAttribs = intArrayOf(
            EGL14.EGL_WIDTH, width, EGL14.EGL_HEIGHT, height, EGL14.EGL_NONE
        )
        val surface = EGL14.eglCreatePbufferSurface(display, chosenConfig, surfaceAttribs, 0)
        EGL14.eglMakeCurrent(display, surface, surface, ctx)
        eglDisplay = display; eglContext = ctx; eglSurface = surface
        surfaceW = width; surfaceH = height
        val e = GlEngine(context.applicationContext)
        e.init()
        engine = e
    }
}
