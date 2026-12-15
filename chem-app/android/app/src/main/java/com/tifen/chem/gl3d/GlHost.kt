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
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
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
                parent?.requestDisallowInterceptTouchEvent(true)
                pointers.clear()
                pointers[event.getPointerId(0)] = PointF(event.x, event.y)
                downTime = event.eventTime
                totalMove = 0f
                maxPointers = 1
            }
            MotionEvent.ACTION_POINTER_DOWN -> {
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

/** GLSurfaceView 渲染器：Compose 状态经 volatile 字段注入，场景切换在 GL 线程执行 */
class GlSceneRenderer(context: Context) : GLSurfaceView.Renderer {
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
    /** GL 线程异常回调（主线程投递由宿主处理）：降级提示 + 安全模式重试，不闪退。 */
    @Volatile var onError: ((Throwable) -> Unit)? = null
    @Volatile private var failed = false

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        try {
            val e = GlEngine(appContext)
            e.init()
            engine = e
            failed = false
            sceneDirty = true
        } catch (t: Throwable) {
            // 含 OutOfMemoryError / 着色器编译失败：旧版未捕获直接闪退
            Log.e("ChemGl3D", "GL init failed", t)
            failed = true
            engine = null
            onError?.invoke(t)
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
            Log.e("ChemGl3D", "GL draw failed", t)
            failed = true
            onError?.invoke(t)
        }
    }
}

/**
 * Compose 宿主：真 3D 场景视图（GLSurfaceView + OpenGL ES 3.0 + 4×MSAA）。
 * scene 变化时在 GL 线程换场景；相机/帧参数每帧注入。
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
    // GL 错误兜底：出错显示降级提示 + 安全模式重试，绝不闪退（vivo X100 修复）
    var glError by remember { mutableStateOf<String?>(null) }
    var retryKey by remember { mutableIntStateOf(0) }
    if (glError != null) {
        Box(
            modifier.fillMaxSize().background(Color(0xFF031A21)),
            contentAlignment = Alignment.Center
        ) {
            Column(
                Modifier.padding(24.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text("3D 渲染暂时不可用", color = Color.White, fontSize = 17.sp,
                    fontWeight = FontWeight.ExtraBold)
                Spacer(Modifier.height(8.dp))
                Text(
                    "已自动切换到省电画质（纹理 512 · 30fps）。点重试以最低负荷重新加载，" +
                        "下方步骤与解析不受影响。",
                    color = Color(0xFFB9D6DE), fontSize = 13.sp, lineHeight = 19.sp
                )
                Spacer(Modifier.height(16.dp))
                Box(
                    Modifier.background(Color(0xFF14B8A6), CircleShape)
                        .clickable { glError = null; retryKey++ }
                        .padding(horizontal = 22.dp, vertical = 12.dp)
                ) {
                    Text("以省电画质重试", color = Color(0xFF04211D), fontSize = 14.sp,
                        fontWeight = FontWeight.Bold)
                }
            }
        }
        return
    }
    // key 分组隔离条件返回后的 slot，避免错误态切换时组合错位
    androidx.compose.runtime.key(retryKey) {
    // 画质变化/重试时重建表面（MSAA/渲染缩放/纹理档位随之生效）
    val preset = AppSettings.effectivePreset()
    val renderer = remember(preset, retryKey) {
        GlSceneRenderer(context).also { r ->
            r.onError = { t ->
                AppSettings.sessionSafeMode = true
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    glError = t.message ?: t.javaClass.simpleName
                }
            }
        }
    }
    val lifecycleOwner = LocalLifecycleOwner.current
    var surfaceView by androidx.compose.runtime.remember(preset) {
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
            // 离开 3D 页：在 GL 线程释放网格/纹理/阴影，防显存叠加闪退
            surfaceView?.queueEvent { renderer.release() }
            surfaceView?.onPause()
        }
    }

    // 帧率上限（lane7）：WHEN_DIRTY + Choreographer 节流，替代旧版 CONTINUOUSLY
    // 无上限渲染（120Hz 屏满帧跑 PBR+阴影是发烫主因）。过热时自动再降帧。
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
                val cap = AppSettings.fpsCapWithThermal(context).coerceAtLeast(10)
                val intervalNs = 1_000_000_000L / cap
                if (frameTimeNs - lastFrameNs >= intervalNs) {
                    // 相位对齐 vsync 网格，避免节流漂移造成帧间隔忽长忽短（不丝滑）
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

    // key(preset)：画质切换时强制重建 GLSurfaceView（MSAA/渲染缩放随之生效）
    androidx.compose.runtime.key(preset, retryKey) {
    AndroidView(
        modifier = modifier,
        factory = { ctx ->
            GlSurfaceView(ctx).apply {
                // SurfaceView 不吃 Compose clip，用 outline 做圆角裁剪
                val radiusPx = 26f * resources.displayMetrics.density
                outlineProvider = object : ViewOutlineProvider() {
                    override fun getOutline(view: View, outline: Outline) {
                        outline.setRoundRect(0, 0, view.width, view.height, radiusPx)
                    }
                }
                clipToOutline = true
                setEGLContextClientVersion(3)
                setEGLConfigChooser(MsaaConfigChooser(preset.msaaSamples))
                // 不保留上下文：离页释放后旧上下文纹理 id 失效，保留反而易在
                // 部分驱动上复活已删资源；重建时贴图后台重解码、纯色占位不黑屏。
                preserveEGLContextOnPause = false
                renderScale = preset.renderScale
                setRenderer(renderer)
                // 按需渲染 + 宿主帧率节流（见上），不再无上限连续渲染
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
            // 注意：不在此 requestRender——time 每帧变化会触发重组，
            // 若在此请求渲染将绕过帧率上限；渲染由 Choreographer 节流统一驱动，
            // 触摸交互在 GlSurfaceView.onTouchEvent 中即时补帧。
        }
    )
    }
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
                Log.e("ChemGl3D", "offscreen render failed", ex)
                null
            }
        }
        return try {
            future.get()
        } catch (ex: Throwable) {
            Log.e("ChemGl3D", "offscreen future failed", ex)
            null
        }
    }

    /** 释放离屏引擎与 EGL 上下文（设置页清理缓存时调用，异步执行）。 */
    fun release() {
        executor.execute {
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
    }

    private fun ensureContext(context: Context, width: Int, height: Int) {
        if (eglContext != null && surfaceW == width && surfaceH == height) {
            EGL14.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext)
            return
        }
        val display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
        val version = IntArray(2)
        EGL14.eglInitialize(display, version, 0, version, 1)
        val configAttribs = intArrayOf(
            EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8,
            EGL14.EGL_BLUE_SIZE, 8, EGL14.EGL_ALPHA_SIZE, 8,
            EGL14.EGL_DEPTH_SIZE, 24,
            EGL14.EGL_RENDERABLE_TYPE, 0x0040 /* EGL_OPENGL_ES3_BIT_KHR */,
            EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
            EGL14.EGL_NONE
        )
        val configs = arrayOfNulls<Egl14Config>(1)
        val num = IntArray(1)
        EGL14.eglChooseConfig(display, configAttribs, 0, configs, 0, 1, num, 0)
        val config = configs[0] ?: throw IllegalStateException("no pbuffer config")
        val contextAttribs = intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 3, EGL14.EGL_NONE)
        val ctx = EGL14.eglCreateContext(display, config, EGL14.EGL_NO_CONTEXT, contextAttribs, 0)
        val surfaceAttribs = intArrayOf(
            EGL14.EGL_WIDTH, width, EGL14.EGL_HEIGHT, height, EGL14.EGL_NONE
        )
        val surface = EGL14.eglCreatePbufferSurface(display, config, surfaceAttribs, 0)
        EGL14.eglMakeCurrent(display, surface, surface, ctx)
        eglDisplay = display; eglContext = ctx; eglSurface = surface
        surfaceW = width; surfaceH = height
        val e = GlEngine(context.applicationContext)
        e.init()
        engine = e
    }
}
