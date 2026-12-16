package com.tifen.chem.gl3d

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.opengl.GLES30
import android.opengl.Matrix
import android.util.Log
import com.tifen.chem.AppSettings
import com.tifen.chem.QualityPreset
import com.tifen.chem.Vec3
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import java.nio.IntBuffer
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.tan

private const val TAG = "ChemGl3D"

/** 一套 PBR 贴图（albedo/normal/roughness/metalness 的 GL 纹理 id） */
class TextureSet(val albedo: Int, val normal: Int, val roughness: Int, val metalness: Int)

/**
 * 贴图仓库：从 assets/textures3d/ 加载 <name>_{albedo,normal,roughness,metalness}.png
 * 与 environment_lab.png。资产由另一条线生成、协调者拷入；缺失时回退纯色/程序化环境，
 * 保证任何阶段都不崩溃、不黑屏。albedo 与环境图按 sRGB 解码，其余线性。
 */
class TextureStore(
    private val context: Context,
    private val preset: QualityPreset = AppSettings.effectivePreset()
) {
    // 闪退修复（2026-12-15，vivo X100 点任何 3D 闪退）：
    // 旧版在 GL 线程首帧 drawItem 内同步解码每套 4 张 PNG，场景 8~12 套材质
    // 远超均衡档缓存上限 6 套，LRU 把本帧还要用的套删掉、下一帧重新解码，
    // 首帧数十次 2048² 解码 + 反复删/建纹理 -> OOM/驱动崩溃。
    // 现：①解码在单线程后台执行，GL 线程每帧至多上传 2 张，未就绪先用纯色
    // 回退，贴图逐套淡入式补齐；②当前场景材质套钉住（pinSceneSets）永不
    // 淘汰，缓存上限只约束场景外残留套；③roughness/metalness 降一档采样
    // （单通道信息，半分辨率无感），无 metalness 文件的套不再尝试打开；
    // ④全程 catch Throwable（含 OOM），失败回退纯色不闪退。
    private val sets = LinkedHashMap<String, TextureSet>(16, 0.75f, true)
    private val pinned = HashSet<String>()
    private val requested = HashSet<String>()
    private var fallbackAlbedo = 0
    private var fallbackNormal = 0
    private var fallbackWhite = 0
    var envTexture = 0; private set
    /** 纯白回退纹理 id（阴影不可用时绑到阴影单元，避免采样不完整深度纹理） */
    val fallbackWhiteId: Int get() = fallbackWhite
    var envFromAsset = false; private set
    val loadedSets = ArrayList<String>()
    val missingSets = ArrayList<String>()

    private class Decoded(val setName: String, val channel: Int, val bitmap: Bitmap?,
                          val srgb: Boolean, val clampV: Boolean)
    private val uploadQueue = java.util.concurrent.ConcurrentLinkedQueue<Decoded>()
    @Volatile private var released = false
    private val decodeExecutor = java.util.concurrent.Executors.newSingleThreadExecutor { r ->
        Thread(r, "chem-tex-decode").apply { isDaemon = true }
    }

    companion object {
        val KNOWN_SETS = listOf(
            "bench", "brushed_steel", "cast_iron", "glass", "rubber", "ceramic", "cork",
            "copper", "zinc", "teal_plastic", "paper_label", "wood"
        )
        /** 只有这 4 套资产带 metalness 图，其余直接用白色回退，不再开不存在的文件。 */
        private val METAL_SETS = setOf("brushed_steel", "cast_iron", "copper", "zinc")
        private const val ENV_KEY = "__env__"
    }

    fun init() {
        // 任一回退纹理失败只降级为 id=0（采样返回黑），不许拖垮整个引擎初始化
        fallbackAlbedo = runCatching { solidTexture(255, 255, 255, 255, srgb = true) }
            .onFailure { Log.e(TAG, "fallback albedo failed", it) }.getOrDefault(0)
        fallbackNormal = runCatching { solidTexture(128, 128, 255, 255, srgb = false) }
            .onFailure { Log.e(TAG, "fallback normal failed", it) }.getOrDefault(0)
        fallbackWhite = runCatching { solidTexture(255, 255, 255, 255, srgb = false) }
            .onFailure { Log.e(TAG, "fallback white failed", it) }.getOrDefault(0)
        // 环境图：先程序化占位，后台解码完成后在 pollUploads 里替换
        envTexture = runCatching { proceduralEnvironment() }
            .onFailure { Log.e(TAG, "procedural env failed", it) }.getOrDefault(fallbackWhite)
        requestDecode(ENV_KEY, 0, "textures3d/environment_lab.png", srgb = true,
            clampV = true, maxSize = preset.textureMaxSize)
        Log.i(TAG, "textures async preset=${preset.label} max=${preset.textureMaxSize}")
    }

    /** 钉住当前场景用到的材质套：帧内/场景内永不淘汰，杜绝删-重解码抖动。 */
    fun pinSceneSets(names: Collection<String>) {
        pinned.clear(); pinned.addAll(names)
        evictOverflow(keep = null)
    }

    /**
     * 取材质套：已上传返回真贴图；未就绪返回纯色回退并排队后台解码，
     * 上传完成后自动替换（sets 内条目更新）。永不阻塞 GL 线程解码。
     */
    fun set(name: String?): TextureSet {
        if (name == null || name !in KNOWN_SETS) {
            return TextureSet(fallbackAlbedo, fallbackNormal, fallbackWhite, fallbackWhite)
        }
        sets[name]?.let { return it }
        val placeholder = TextureSet(fallbackAlbedo, fallbackNormal, fallbackWhite, fallbackWhite)
        sets[name] = placeholder
        if (requested.add(name)) {
            val half = max(256, preset.textureMaxSize / 2)
            requestDecode(name, 0, "textures3d/${name}_albedo.png", true, false, preset.textureMaxSize)
            requestDecode(name, 1, "textures3d/${name}_normal.png", false, false, preset.textureMaxSize)
            requestDecode(name, 2, "textures3d/${name}_roughness.png", false, false, half)
            if (name in METAL_SETS) {
                requestDecode(name, 3, "textures3d/${name}_metalness.png", false, false, half)
            }
        }
        evictOverflow(keep = name)
        return placeholder
    }

    private fun requestDecode(setName: String, channel: Int, path: String,
                              srgb: Boolean, clampV: Boolean, maxSize: Int) {
        try {
            decodeExecutor.execute {
                if (released) return@execute
                val bmp = decodeAsset(path, maxSize)
                if (released) { bmp?.recycle(); return@execute }
                uploadQueue.add(Decoded(setName, channel, bmp, srgb, clampV))
            }
        } catch (t: Throwable) {
            Log.w(TAG, "texture decode queue failed $path: ${t.message}")
        }
    }

    /**
     * GL 线程每帧调用：至多上传 budget 张已解码贴图，把解码/上传尖峰摊到
     * 多帧，动画不卡顿。返回是否还有待上传（宿主可据此继续请求帧）。
     */
    fun pollUploads(budget: Int = 2): Boolean {
        var done = 0
        while (done < budget) {
            val d = uploadQueue.poll() ?: break
            done++
            val bmp = d.bitmap
            if (bmp == null) {
                if (d.setName != ENV_KEY && d.channel == 0) missingSets.add(d.setName)
                continue
            }
            if (released) { bmp.recycle(); continue }
            val id = try { uploadBitmap(bmp, d.srgb, d.clampV) } catch (t: Throwable) {
                Log.w(TAG, "texture upload failed ${d.setName}/${d.channel}: ${t.message}"); 0
            }
            bmp.recycle()
            if (id == 0) continue
            if (d.setName == ENV_KEY) {
                if (envTexture != 0) GLES30.glDeleteTextures(1, intArrayOf(envTexture), 0)
                envTexture = id; envFromAsset = true
                continue
            }
            val cur = sets[d.setName]
            if (cur == null) { // 已被淘汰：直接删，避免泄漏
                GLES30.glDeleteTextures(1, intArrayOf(id), 0); continue
            }
            sets[d.setName] = when (d.channel) {
                0 -> TextureSet(id, cur.normal, cur.roughness, cur.metalness)
                1 -> TextureSet(cur.albedo, id, cur.roughness, cur.metalness)
                2 -> TextureSet(cur.albedo, cur.normal, id, cur.metalness)
                else -> TextureSet(cur.albedo, cur.normal, cur.roughness, id)
            }
            if (d.channel == 0 && d.setName !in loadedSets) loadedSets.add(d.setName)
        }
        return uploadQueue.isNotEmpty()
    }

    private fun evictOverflow(keep: String?) {
        while (sets.size > preset.textureCacheSets + pinned.size) {
            val eldestKey = sets.keys.firstOrNull { it != keep && it !in pinned } ?: break
            val evicted = sets.remove(eldestKey) ?: break
            requested.remove(eldestKey)
            deleteTextureSet(evicted)
            Log.i(TAG, "texture LRU evict $eldestKey (cache=${sets.size})")
        }
    }

    private fun deleteTextureSet(set: TextureSet) {
        val ids = intArrayOf(set.albedo, set.normal, set.roughness, set.metalness)
            .filter { it != 0 && it != fallbackAlbedo && it != fallbackNormal && it != fallbackWhite }
            .distinct().toIntArray()
        if (ids.isNotEmpty()) GLES30.glDeleteTextures(ids.size, ids, 0)
    }

    /** 释放全部纹理并停解码线程（离开 3D 页/上下文销毁前在 GL 线程调用）。 */
    fun release() {
        released = true
        try { decodeExecutor.shutdownNow() } catch (t: Throwable) { /* ignore */ }
        while (true) {
            val d = uploadQueue.poll() ?: break
            d.bitmap?.recycle()
        }
        for (set in sets.values) deleteTextureSet(set)
        sets.clear(); pinned.clear(); requested.clear()
        val rest = intArrayOf(fallbackAlbedo, fallbackNormal, fallbackWhite, envTexture)
            .filter { it != 0 }.distinct().toIntArray()
        if (rest.isNotEmpty()) GLES30.glDeleteTextures(rest.size, rest, 0)
        fallbackAlbedo = 0; fallbackNormal = 0; fallbackWhite = 0; envTexture = 0
    }

    /** 后台线程解码：先读尺寸再按上限降采样；OOM 等 Throwable 一律回退 null。 */
    private fun decodeAsset(path: String, maxSize: Int): Bitmap? {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            context.assets.open(path).use { BitmapFactory.decodeStream(it, null, bounds) }
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
            var sample = 1
            var w = bounds.outWidth; var h = bounds.outHeight
            while (max(w, h) / 2 >= maxSize) { sample *= 2; w /= 2; h /= 2 }
            val opts = BitmapFactory.Options().apply {
                inSampleSize = sample
                inPreferredConfig = Bitmap.Config.ARGB_8888
            }
            context.assets.open(path).use { BitmapFactory.decodeStream(it, null, opts) }
        } catch (t: Throwable) {
            Log.w(TAG, "texture decode failed $path: ${t.message}")
            null
        }
    }

    /**
     * 直传纹理（不再走 GLUtils.texImage2D）：GLUtils 带 internalFormat 的
     * 重载在部分 Mali/联发科驱动上对 sRGB8_ALPHA8 抛 IllegalArgument 或
     * 生成 GL 错误且被吞，表现为整页 3D 不可用。现手动 copyPixelsToBuffer
     * + glTexImage2D，并逐级校验 glGetError：sRGB 失败退 RGBA8，mipmap
     * 失败（如 NPOT 在旧驱动上）退 LINEAR 无 mipmap，绝不因一张贴图挂全场。
     */
    private fun uploadBitmap(bitmap: Bitmap, srgb: Boolean, clampV: Boolean = false): Int {
        val ids = IntArray(1)
        GLES30.glGenTextures(1, ids, 0)
        val id = ids[0]
        if (id == 0) return 0
        val bmp = if (bitmap.config == Bitmap.Config.ARGB_8888) bitmap
            else bitmap.copy(Bitmap.Config.ARGB_8888, false) ?: return 0
        val pixels = ByteBuffer.allocateDirect(bmp.width * bmp.height * 4)
            .order(ByteOrder.nativeOrder())
        bmp.copyPixelsToBuffer(pixels)
        pixels.position(0)
        if (bmp !== bitmap) bmp.recycle()
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, id)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_REPEAT)
        GLES30.glTexParameteri(
            GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T,
            if (clampV) GLES30.GL_CLAMP_TO_EDGE else GLES30.GL_REPEAT
        )
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
        fun upload(internal: Int): Boolean {
            while (GLES30.glGetError() != GLES30.GL_NO_ERROR) { /* 清残留错误 */ }
            pixels.position(0)
            GLES30.glTexImage2D(
                GLES30.GL_TEXTURE_2D, 0, internal, bitmap.width, bitmap.height, 0,
                GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, pixels
            )
            return GLES30.glGetError() == GLES30.GL_NO_ERROR
        }
        val internal = if (srgb) GLES30.GL_SRGB8_ALPHA8 else GLES30.GL_RGBA8
        if (!upload(internal) && internal != GLES30.GL_RGBA8) {
            Log.w(TAG, "sRGB texture upload rejected, retry RGBA8 ${bitmap.width}x${bitmap.height}")
            if (!upload(GLES30.GL_RGBA8)) {
                GLES30.glDeleteTextures(1, ids, 0)
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, 0)
                return 0
            }
        }
        GLES30.glTexParameteri(
            GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR_MIPMAP_LINEAR
        )
        GLES30.glGenerateMipmap(GLES30.GL_TEXTURE_2D)
        if (GLES30.glGetError() != GLES30.GL_NO_ERROR) {
            Log.w(TAG, "mipmap generation rejected, LINEAR only ${bitmap.width}x${bitmap.height}")
            GLES30.glTexParameteri(
                GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR
            )
        }
        applyAnisotropy()
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, 0)
        return id
    }

    private fun solidTexture(r: Int, g: Int, b: Int, a: Int, srgb: Boolean): Int {
        val bmp = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888)
        bmp.eraseColor(android.graphics.Color.argb(a, r, g, b))
        val id = uploadBitmap(bmp, srgb)
        bmp.recycle()
        return id
    }

    /**
     * 程序化实验室环境（environment_lab.png 解码完成前的占位/缺失回退）：
     * 深青墙面 + 顶部灯带 + 两扇亮窗 + 台面反光，sRGB 等距柱状图。
     */
    private fun proceduralEnvironment(): Int {
        val w = 512; val h = 256
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val px = IntArray(w * h)
        for (y in 0 until h) {
            val v = y.toFloat() / h // 0 顶(天顶) .. 1 底
            for (x in 0 until w) {
                val u = x.toFloat() / w
                var r: Float; var g: Float; var b: Float
                when {
                    v < 0.18f -> { r = 0.75f; g = 0.85f; b = 0.88f }          // 天花灯带
                    v < 0.52f -> { r = 0.10f; g = 0.30f; b = 0.34f }          // 深青墙面
                    v < 0.62f -> { r = 0.16f; g = 0.42f; b = 0.44f }          // 墙面高光带
                    else -> { r = 0.05f; g = 0.13f; b = 0.15f }                // 地面
                }
                fun blob(cu: Float, cv: Float, rad: Float, cr: Float, cg: Float, cb: Float, strength: Float) {
                    var du = kotlin.math.abs(u - cu); if (du > 0.5f) du = 1f - du
                    val dv = (v - cv) * 2f
                    val d2 = du * du + dv * dv
                    val f = strength * kotlin.math.exp(-d2 / (rad * rad))
                    r += cr * f; g += cg * f; b += cb * f
                }
                blob(0.22f, 0.34f, 0.10f, 0.85f, 0.95f, 1.0f, 1.5f)
                blob(0.72f, 0.30f, 0.08f, 0.80f, 0.92f, 1.0f, 1.2f)
                blob(0.50f, 0.16f, 0.06f, 1.0f, 0.72f, 0.42f, 1.1f)
                blob(0.05f, 0.55f, 0.12f, 0.10f, 0.55f, 0.50f, 0.7f)
                px[y * w + x] = android.graphics.Color.rgb(
                    (r.coerceIn(0f, 1f) * 255).toInt(),
                    (g.coerceIn(0f, 1f) * 255).toInt(),
                    (b.coerceIn(0f, 1f) * 255).toInt()
                )
            }
        }
        bmp.setPixels(px, 0, w, 0, 0, w, h)
        val id = uploadBitmap(bmp, srgb = true, clampV = true)
        bmp.recycle()
        return id
    }

    private fun applyAnisotropy() {
        val ext = GLES30.glGetString(GLES30.GL_EXTENSIONS) ?: return
        if (ext.contains("GL_EXT_texture_filter_anisotropic")) {
            val maxAniso = FloatArray(1)
            GLES30.glGetFloatv(0x84FF, maxAniso, 0) // GL_MAX_TEXTURE_MAX_ANISOTROPY_EXT
            GLES30.glTexParameterf(GLES30.GL_TEXTURE_2D, 0x84FE, min(preset.anisotropy, maxAniso[0]))
        }
    }
}

private class GpuMesh(val vao: Int, val vbo: Int, val ebo: Int, val indexCount: Int)

private class Program(val id: Int) {
    fun delete() { if (id != 0) GLES30.glDeleteProgram(id) }
    private val locations = HashMap<String, Int>()
    fun loc(name: String): Int = locations.getOrPut(name) { GLES30.glGetUniformLocation(id, name) }
    fun use() = GLES30.glUseProgram(id)
}

private fun compileProgram(vert: String, frag: String, name: String): Program {
    fun shader(type: Int, src: String): Int {
        val s = GLES30.glCreateShader(type)
        GLES30.glShaderSource(s, src)
        GLES30.glCompileShader(s)
        val status = IntArray(1)
        GLES30.glGetShaderiv(s, GLES30.GL_COMPILE_STATUS, status, 0)
        if (status[0] == 0) {
            val log = GLES30.glGetShaderInfoLog(s)
            GLES30.glDeleteShader(s)
            Log.e(TAG, "$name shader compile failed: $log")
            throw IllegalStateException("着色器 $name 编译失败：${log?.trim()?.take(300)}")
        }
        return s
    }
    val p = GLES30.glCreateProgram()
    if (p == 0) throw IllegalStateException("着色器 $name 创建失败（glCreateProgram=0）")
    val vs = shader(GLES30.GL_VERTEX_SHADER, vert)
    val fs = try { shader(GLES30.GL_FRAGMENT_SHADER, frag) } catch (t: Throwable) {
        GLES30.glDeleteShader(vs); GLES30.glDeleteProgram(p); throw t
    }
    GLES30.glAttachShader(p, vs)
    GLES30.glAttachShader(p, fs)
    GLES30.glLinkProgram(p)
    GLES30.glDeleteShader(vs)
    GLES30.glDeleteShader(fs)
    val status = IntArray(1)
    GLES30.glGetProgramiv(p, GLES30.GL_LINK_STATUS, status, 0)
    if (status[0] == 0) {
        val log = GLES30.glGetProgramInfoLog(p)
        GLES30.glDeleteProgram(p)
        Log.e(TAG, "$name program link failed: $log")
        throw IllegalStateException("着色器 $name 链接失败：${log?.trim()?.take(300)}")
    }
    return Program(p)
}

/**
 * 渲染路径三级（线 A）：FULL 完整 PBR+阴影+环境；SIMPLE 简化光照
 * （单贴图、无阴影/环境/法线贴图、粒子减半）；MINIMAL 极简纯色
 * （零纹理、无阴影/粒子）。初始化或绘制在某级失败时自动降到下一级
 * 真正换程序重试，而不是原样重试同一程序。降级原因经 diagnostics
 * 上报宿主明示，绝不悄悄缩水。
 */
enum class GlRenderPath(val label: String, val detail: String) {
    FULL("完整画质", "PBR 光照 · 阴影 · 环境反射"),
    SIMPLE("简化画质", "简化光照 · 无阴影/环境反射 · 粒子减半"),
    MINIMAL("极简画质", "纯色光照 · 无贴图/阴影/粒子，装置与步骤完整保留");
    fun next(): GlRenderPath? = entries.getOrNull(ordinal + 1)
}

/**
 * 真 3D 渲染引擎（OpenGL ES 3.0）：
 * 阴影贴图预渲染 -> 环境背景 -> 不透明 PBR（前到后）-> 透明玻璃/液体（后到前，
 * 玻璃背面+正面两遍）-> 粒子（GL_POINTS）-> 标签广告牌与引线。
 * 支持 MSAA（EGL 配置由宿主选择 4×，不可用回退 0×）。
 */
class GlEngine(
    private val context: Context,
    private val startPath: GlRenderPath = GlRenderPath.FULL
) {
    private lateinit var textures: TextureStore
    private lateinit var pbr: Program
    private var depthProg: Program? = null
    private var bgProg: Program? = null
    private var particleProg: Program? = null
    private var labelProg: Program? = null
    private var lineProg: Program? = null
    /** 实际生效路径（可能低于 startPath：完整程序编译失败时自动降级） */
    var activePath: GlRenderPath = startPath
        private set
    /** 降级/子系统关闭原因（用户可读短句），宿主据此明示，不吞错误 */
    val diagnostics = ArrayList<String>()
    /** 诊断新增回调（GL 线程）：宿主投递主线程显示降级提示 */
    @Volatile var onDiagnostic: ((String) -> Unit)? = null
    private val failedMeshes = java.util.Collections.newSetFromMap(
        java.util.IdentityHashMap<MeshData, Boolean>())
    private val failedItems = java.util.Collections.newSetFromMap(
        java.util.IdentityHashMap<DrawItem, Boolean>())
    private var onFrameDisabled = false
    private var particlesDisabled = false
    private var labelsDisabled = false
    private var bgDisabled = false

    private fun diagnose(message: String) {
        Log.e(TAG, "GL degrade: $message")
        synchronized(diagnostics) { if (message !in diagnostics) diagnostics.add(message) }
        onDiagnostic?.invoke(message)
    }

    /** 本引擎实例的画质（创建时锁定，切换画质后新开 3D 页生效） */
    val preset: QualityPreset = AppSettings.effectivePreset()
    private val gpuMeshes = HashMap<MeshData, GpuMesh>()
    private var shadowFbo = 0
    private var shadowTex = 0
    private val shadowSize = preset.shadowSize
    private var frameCounter = 0L
    private val opaqueBuf = ArrayList<DrawItem>(128)
    private val transparentBuf = ArrayList<DrawItem>(128)
    private var shadowDirty = true
    private var shadowOk = false

    private var particleVao = 0
    private var particleVbo = 0
    private val maxParticles = 8192
    private val particleData = FloatArray(maxParticles * 9) // pos3 color4 size kind
    private val particleUploadBuf: FloatBuffer = ByteBuffer.allocateDirect(maxParticles * 9 * 4)
        .order(ByteOrder.nativeOrder()).asFloatBuffer()
    private val labelUploadBuf: FloatBuffer = ByteBuffer.allocateDirect(6 * 5 * 4)
        .order(ByteOrder.nativeOrder()).asFloatBuffer()
    private var lineDataBuf = FloatArray(64 * 2 * 7)
    private val lineUploadBuf: FloatBuffer = ByteBuffer.allocateDirect(512 * 7 * 4)
        .order(ByteOrder.nativeOrder()).asFloatBuffer()
    private val labelQuad = FloatArray(6 * 5)
    private var lastHex = Int.MIN_VALUE
    private var lastHexLinear = FloatArray(3)

    private var labelVao = 0
    private var labelVbo = 0
    private val labelTextures = HashMap<String, Pair<Int, Float>>() // key -> (texId, aspect)

    private var lineVao = 0
    private var lineVbo = 0

    var scene: GlScene? = null
    val camera = GlCamera()
    /** 期望完整可见的世界宽度（竖屏自动拉远相机），0 表示不适配 */
    var fitWidth: Float = 0f
    private var bgVao = 0
    val frame = GlFrameState()
    private var width = 1
    private var height = 1
    private var initialized = false

    fun init() {
        MeshLod.factor = preset.lodFactor
        textures = TextureStore(context, preset)
        textures.init()
        // 主程序逐级降级：完整 PBR 编译/链接失败（Mali 驱动确定性失败的
        // 最可能点）自动换简化/极简程序，而不是整页不可用、重试原样再挂。
        var path = startPath
        while (true) {
            try {
                pbr = when (path) {
                    GlRenderPath.FULL ->
                        compileProgram(GlShaders.PBR_VERT, GlShaders.PBR_FRAG, "pbr")
                    GlRenderPath.SIMPLE ->
                        compileProgram(GlShaders.SIMPLE_VERT, GlShaders.SIMPLE_FRAG, "simple")
                    GlRenderPath.MINIMAL ->
                        compileProgram(GlShaders.SIMPLE_VERT, GlShaders.MINIMAL_FRAG, "minimal")
                }
                activePath = path
                break
            } catch (t: Throwable) {
                val next = path.next() ?: throw t
                diagnose("${path.label}程序不可用（${t.message}），已自动切换${next.label}")
                path = next
            }
        }
        // 子系统程序各自独立：任一失败只关该子系统，不拖垮整场
        if (activePath == GlRenderPath.FULL) {
            depthProg = try {
                compileProgram(GlShaders.DEPTH_VERT, GlShaders.DEPTH_FRAG, "depth")
            } catch (t: Throwable) {
                diagnose("阴影程序不可用，已关闭阴影：${t.message}"); null
            }
            if (depthProg != null) {
                try { createShadowMap() } catch (t: Throwable) {
                    shadowOk = false
                    diagnose("阴影贴图创建失败，已关闭阴影：${t.message}")
                }
                if (!shadowOk && diagnostics.none { it.contains("阴影") }) {
                    diagnose("阴影贴图不完整，已关闭阴影（其余画质不变）")
                }
            }
        }
        bgProg = try {
            compileProgram(GlShaders.BG_VERT, GlShaders.BG_FRAG, "bg")
        } catch (t: Throwable) {
            bgDisabled = true
            diagnose("背景程序不可用，已改纯色背景：${t.message}"); null
        }
        if (activePath != GlRenderPath.MINIMAL) {
            particleProg = try {
                compileProgram(GlShaders.PARTICLE_VERT, GlShaders.PARTICLE_FRAG, "particle")
            } catch (t: Throwable) {
                particlesDisabled = true
                diagnose("粒子程序不可用，已关闭粒子：${t.message}"); null
            }
        } else {
            particlesDisabled = true
        }
        labelProg = try {
            compileProgram(GlShaders.LABEL_VERT, GlShaders.LABEL_FRAG, "label")
        } catch (t: Throwable) {
            labelsDisabled = true
            diagnose("标注程序不可用，已关闭仪器标注：${t.message}"); null
        }
        lineProg = try {
            compileProgram(GlShaders.LINE_VERT, GlShaders.LINE_FRAG, "line")
        } catch (t: Throwable) {
            diagnose("引线程序不可用，已关闭标注引线：${t.message}"); null
        }
        createDynamicBuffers()
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthFunc(GLES30.GL_LEQUAL)
        GLES30.glEnable(GLES30.GL_CULL_FACE)
        GLES30.glCullFace(GLES30.GL_BACK)
        initialized = true
        Log.i(TAG, "GL ${GLES30.glGetString(GLES30.GL_VERSION)} " +
            "renderer=${GLES30.glGetString(GLES30.GL_RENDERER)} path=$activePath preset=${preset.label}")
    }

    fun resize(w: Int, h: Int) {
        width = max(w, 1); height = max(h, 1)
    }

    /** 换场景时释放旧场景的 GPU 网格（GL 线程调用） */
    fun replaceScene(newScene: GlScene?) {
        val old = scene
        if (old != null && old !== newScene) {
            val keep = newScene?.items?.map { it.mesh }?.toHashSet() ?: emptySet()
            val toDelete = gpuMeshes.keys.filter { it !in keep }
            for (mesh in toDelete) {
                val gpu = gpuMeshes.remove(mesh) ?: continue
                GLES30.glDeleteVertexArrays(1, intArrayOf(gpu.vao), 0)
                GLES30.glDeleteBuffers(2, intArrayOf(gpu.vbo, gpu.ebo), 0)
            }
        }
        scene = newScene
        shadowDirty = true
        // 钉住本场景全部材质套，帧内永不被 LRU 淘汰（旧版闪退/抖动根因之一）
        if (::textures.isInitialized) {
            textures.pinSceneSets(
                newScene?.items?.mapNotNull { it.material.texSet }?.toSet() ?: emptySet()
            )
        }
    }

    /**
     * 释放全部 GPU 资源（网格/标签纹理/阴影/缓冲/纹理套），GL 线程调用。
     * 离开 3D 页时由宿主排队执行，防止多场景叠加占满显存导致闪退。
     */
    fun release() {
        if (!initialized) return
        for (gpu in gpuMeshes.values) {
            GLES30.glDeleteVertexArrays(1, intArrayOf(gpu.vao), 0)
            GLES30.glDeleteBuffers(2, intArrayOf(gpu.vbo, gpu.ebo), 0)
        }
        gpuMeshes.clear()
        val labelIds = labelTextures.values.map { it.first }.filter { it != 0 }.toIntArray()
        if (labelIds.isNotEmpty()) GLES30.glDeleteTextures(labelIds.size, labelIds, 0)
        labelTextures.clear()
        if (shadowTex != 0) GLES30.glDeleteTextures(1, intArrayOf(shadowTex), 0)
        if (shadowFbo != 0) GLES30.glDeleteFramebuffers(1, intArrayOf(shadowFbo), 0)
        shadowTex = 0; shadowFbo = 0
        val vaos = intArrayOf(particleVao, labelVao, lineVao, bgVao).filter { it != 0 }.toIntArray()
        if (vaos.isNotEmpty()) GLES30.glDeleteVertexArrays(vaos.size, vaos, 0)
        val vbos = intArrayOf(particleVbo, labelVbo, lineVbo).filter { it != 0 }.toIntArray()
        if (vbos.isNotEmpty()) GLES30.glDeleteBuffers(vbos.size, vbos, 0)
        particleVao = 0; labelVao = 0; lineVao = 0; bgVao = 0
        particleVbo = 0; labelVbo = 0; lineVbo = 0
        if (::textures.isInitialized) textures.release()
        if (::pbr.isInitialized) pbr.delete()
        depthProg?.delete(); bgProg?.delete(); particleProg?.delete()
        labelProg?.delete(); lineProg?.delete()
        depthProg = null; bgProg = null; particleProg = null
        labelProg = null; lineProg = null
        failedMeshes.clear(); failedItems.clear()
        scene = null
        initialized = false
        Log.i(TAG, "GL engine released preset=${preset.label}")
    }

    private fun createShadowMap() {
        val texIds = IntArray(1)
        GLES30.glGenTextures(1, texIds, 0)
        shadowTex = texIds[0]
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, shadowTex)
        GLES30.glTexImage2D(
            GLES30.GL_TEXTURE_2D, 0, GLES30.GL_DEPTH_COMPONENT24,
            shadowSize, shadowSize, 0, GLES30.GL_DEPTH_COMPONENT, GLES30.GL_UNSIGNED_INT, null
        )
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
        val fbos = IntArray(1)
        GLES30.glGenFramebuffers(1, fbos, 0)
        shadowFbo = fbos[0]
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, shadowFbo)
        GLES30.glFramebufferTexture2D(
            GLES30.GL_FRAMEBUFFER, GLES30.GL_DEPTH_ATTACHMENT, GLES30.GL_TEXTURE_2D, shadowTex, 0
        )
        GLES30.glDrawBuffers(1, intArrayOf(GLES30.GL_NONE), 0)
        GLES30.glReadBuffer(GLES30.GL_NONE)
        val status = GLES30.glCheckFramebufferStatus(GLES30.GL_FRAMEBUFFER)
        shadowOk = status == GLES30.GL_FRAMEBUFFER_COMPLETE
        if (!shadowOk) Log.e(TAG, "shadow FBO incomplete: $status (shadows disabled, no crash)")
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
    }

    private fun createDynamicBuffers() {
        // 粒子
        var ids = IntArray(1)
        GLES30.glGenVertexArrays(1, ids, 0); particleVao = ids[0]
        GLES30.glGenBuffers(1, ids, 0); particleVbo = ids[0]
        GLES30.glBindVertexArray(particleVao)
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, particleVbo)
        GLES30.glBufferData(
            GLES30.GL_ARRAY_BUFFER, maxParticles * 9 * 4, null, GLES30.GL_DYNAMIC_DRAW
        )
        val stride = 9 * 4
        GLES30.glEnableVertexAttribArray(0)
        GLES30.glVertexAttribPointer(0, 3, GLES30.GL_FLOAT, false, stride, 0)
        GLES30.glEnableVertexAttribArray(1)
        GLES30.glVertexAttribPointer(1, 4, GLES30.GL_FLOAT, false, stride, 12)
        GLES30.glEnableVertexAttribArray(2)
        GLES30.glVertexAttribPointer(2, 1, GLES30.GL_FLOAT, false, stride, 28)
        GLES30.glEnableVertexAttribArray(3)
        GLES30.glVertexAttribPointer(3, 1, GLES30.GL_FLOAT, false, stride, 32)
        // 标签四边形
        GLES30.glGenVertexArrays(1, ids, 0); labelVao = ids[0]
        GLES30.glGenBuffers(1, ids, 0); labelVbo = ids[0]
        GLES30.glBindVertexArray(labelVao)
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, labelVbo)
        GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, 6 * 5 * 4, null, GLES30.GL_DYNAMIC_DRAW)
        GLES30.glEnableVertexAttribArray(0)
        GLES30.glVertexAttribPointer(0, 3, GLES30.GL_FLOAT, false, 20, 0)
        GLES30.glEnableVertexAttribArray(1)
        GLES30.glVertexAttribPointer(1, 2, GLES30.GL_FLOAT, false, 20, 12)
        // 引线
        GLES30.glGenVertexArrays(1, ids, 0); lineVao = ids[0]
        GLES30.glGenBuffers(1, ids, 0); lineVbo = ids[0]
        GLES30.glBindVertexArray(lineVao)
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, lineVbo)
        GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, 512 * 7 * 4, null, GLES30.GL_DYNAMIC_DRAW)
        GLES30.glEnableVertexAttribArray(0)
        GLES30.glVertexAttribPointer(0, 3, GLES30.GL_FLOAT, false, 28, 0)
        GLES30.glEnableVertexAttribArray(1)
        GLES30.glVertexAttribPointer(1, 4, GLES30.GL_FLOAT, false, 28, 12)
        GLES30.glBindVertexArray(0)
    }

    private fun gpuMesh(mesh: MeshData): GpuMesh? {
        gpuMeshes[mesh]?.let { return it }
        if (mesh in failedMeshes) return null
        return try {
            uploadMesh(mesh)
        } catch (t: Throwable) {
            // 单个网格上传 OOM/驱动异常只跳过该件仪器，其余场景继续渲染
            failedMeshes.add(mesh)
            diagnose("一件仪器模型加载失败已跳过（${t.javaClass.simpleName}：${t.message}）")
            null
        }
    }

    private fun uploadMesh(mesh: MeshData): GpuMesh {
        val vaoIds = IntArray(1); GLES30.glGenVertexArrays(1, vaoIds, 0)
        val bufIds = IntArray(2); GLES30.glGenBuffers(2, bufIds, 0)
        GLES30.glBindVertexArray(vaoIds[0])
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, bufIds[0])
        val vb: FloatBuffer = ByteBuffer.allocateDirect(mesh.vertices.size * 4)
            .order(ByteOrder.nativeOrder()).asFloatBuffer()
        vb.put(mesh.vertices); vb.position(0)
        GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, mesh.vertices.size * 4, vb, GLES30.GL_STATIC_DRAW)
        GLES30.glBindBuffer(GLES30.GL_ELEMENT_ARRAY_BUFFER, bufIds[1])
        val ib: IntBuffer = ByteBuffer.allocateDirect(mesh.indices.size * 4)
            .order(ByteOrder.nativeOrder()).asIntBuffer()
        ib.put(mesh.indices); ib.position(0)
        GLES30.glBufferData(GLES30.GL_ELEMENT_ARRAY_BUFFER, mesh.indices.size * 4, ib, GLES30.GL_STATIC_DRAW)
        val stride = MeshData.STRIDE * 4
        GLES30.glEnableVertexAttribArray(0)
        GLES30.glVertexAttribPointer(0, 3, GLES30.GL_FLOAT, false, stride, 0)
        GLES30.glEnableVertexAttribArray(1)
        GLES30.glVertexAttribPointer(1, 3, GLES30.GL_FLOAT, false, stride, 12)
        GLES30.glEnableVertexAttribArray(2)
        GLES30.glVertexAttribPointer(2, 2, GLES30.GL_FLOAT, false, stride, 24)
        GLES30.glEnableVertexAttribArray(3)
        GLES30.glVertexAttribPointer(3, 4, GLES30.GL_FLOAT, false, stride, 32)
        GLES30.glBindVertexArray(0)
        val gpu = GpuMesh(vaoIds[0], bufIds[0], bufIds[1], mesh.indices.size)
        gpuMeshes[mesh] = gpu
        return gpu
    }

    // 方向光：右上前方照入实验室
    private val dirLightDir = Vec3(-0.45f, -0.85f, -0.35f).normalized()
    private val dirLightColor = floatArrayOf(2.6f, 2.55f, 2.4f)

    /** 是否仍有贴图在后台解码/待上传（宿主据此保持请求帧直至补齐）。 */
    @Volatile var texturesPending: Boolean = false
        private set

    fun draw() {
        if (!initialized) return
        // 每帧至多上传 2 张后台解码完成的贴图，摊平首帧尖峰保丝滑
        texturesPending = textures.pollUploads(2)
        val sc = scene
        GLES30.glViewport(0, 0, width, height)
        if (sc == null) {
            GLES30.glClearColor(0.012f, 0.05f, 0.06f, 1f)
            GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT or GLES30.GL_DEPTH_BUFFER_BIT)
            return
        }
        if (!onFrameDisabled) {
            try {
                sc.onFrame?.invoke(frame, sc)
            } catch (t: Throwable) {
                onFrameDisabled = true
                diagnose("场景动画更新失败，已停在静态装置：${t.javaClass.simpleName}：${t.message}")
            }
        }

        val aspect = width.toFloat() / height
        if (fitWidth > 0f) {
            val tanHalf = tan(camera.fovDeg * PI.toFloat() / 360f)
            val needed = fitWidth / (2f * tanHalf * aspect)
            if (camera.distance < needed) camera.distance = needed
        }
        val view = camera.viewMatrix()
        val proj = camera.projMatrix(aspect)
        val viewProj = Mat.multiply(proj, view)
        val eye = camera.eye()

        // ---- 阴影贴图 ----
        val lightPos = sc.shadowCenter - dirLightDir * 14f
        val lightView = FloatArray(16)
        Matrix.setLookAtM(
            lightView, 0, lightPos.x, lightPos.y, lightPos.z,
            sc.shadowCenter.x, sc.shadowCenter.y, sc.shadowCenter.z, 0f, 1f, 0f
        )
        val lightProj = FloatArray(16)
        val r = sc.shadowRadius
        Matrix.orthoM(lightProj, 0, -r, r, -r, r, 2f, 30f)
        val lightVP = Mat.multiply(lightProj, lightView)
        // 阴影隔帧更新（省电档 4 帧一次）：静态/慢动画下阴影变化肉眼难辨，
        // 却省下整遍深度渲染，是降发热的关键一刀；换场景时强制刷新。
        frameCounter++
        if (shadowOk && depthProg != null &&
            (shadowDirty || frameCounter % preset.shadowEveryFrames == 0L)) {
            try {
                renderShadow(sc, lightVP)
            } catch (t: Throwable) {
                shadowOk = false
                diagnose("阴影渲染失败，已关闭阴影：${t.javaClass.simpleName}：${t.message}")
                GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
            }
            shadowDirty = false
        }

        // ---- 主画面 ----
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        GLES30.glViewport(0, 0, width, height)
        GLES30.glClearColor(0.012f, 0.05f, 0.06f, 1f)
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT or GLES30.GL_DEPTH_BUFFER_BIT)
        if (!bgDisabled && bgProg != null) {
            try {
                drawBackground(sc, aspect)
            } catch (t: Throwable) {
                bgDisabled = true
                diagnose("背景渲染失败，已改纯色背景：${t.javaClass.simpleName}：${t.message}")
                GLES30.glDepthMask(true); GLES30.glEnable(GLES30.GL_DEPTH_TEST)
            }
        }

        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthMask(true)
        GLES30.glDisable(GLES30.GL_BLEND)

        pbr.use()
        bindCommonUniforms(sc, view, proj, lightVP, eye)

        // 复用列表与距离缓存，避免每帧 filter/sortedBy 与 Vec3 分配（GC 抖动）
        opaqueBuf.clear(); transparentBuf.clear()
        for (item in sc.items) {
            if (!item.visible) continue
            val dx = item.sortCenter.x - eye.x
            val dy = item.sortCenter.y - eye.y
            val dz = item.sortCenter.z - eye.z
            item.sortDist = kotlin.math.sqrt(dx * dx + dy * dy + dz * dz)
            if (item.material.transparent) transparentBuf.add(item) else opaqueBuf.add(item)
        }
        opaqueBuf.sortBy { it.sortDist }
        transparentBuf.sortByDescending { it.sortDist + it.sortBias }
        val opaque = opaqueBuf
        val transparent = transparentBuf

        for (item in opaque) drawItemSafe(item)
        // 透明：玻璃/液体后到前混合，不写深度（避免互相遮挡伪影）
        GLES30.glEnable(GLES30.GL_BLEND)
        GLES30.glBlendFunc(GLES30.GL_SRC_ALPHA, GLES30.GL_ONE_MINUS_SRC_ALPHA)
        for (item in transparent) {
            GLES30.glDepthMask(item.material.depthWrite)
            if (item.material.glass && !item.material.doubleSided) {
                // 先背面后正面，呈现双壁厚度感
                GLES30.glEnable(GLES30.GL_CULL_FACE)
                GLES30.glCullFace(GLES30.GL_FRONT)
                drawItemSafe(item)
                GLES30.glCullFace(GLES30.GL_BACK)
                drawItemSafe(item)
            } else {
                drawItemSafe(item)
            }
        }
        GLES30.glDepthMask(true)

        if (!particlesDisabled && particleProg != null) {
            try {
                drawParticles(sc, viewProj)
            } catch (t: Throwable) {
                particlesDisabled = true
                diagnose("粒子渲染失败，已关闭粒子：${t.javaClass.simpleName}：${t.message}")
                GLES30.glDepthMask(true)
            }
        }
        if (frame.showLabels && !labelsDisabled && labelProg != null) {
            try {
                drawLabels(sc, viewProj)
            } catch (t: Throwable) {
                labelsDisabled = true
                diagnose("仪器标注渲染失败，已关闭标注：${t.javaClass.simpleName}：${t.message}")
                GLES30.glDepthMask(true)
            }
        }
        GLES30.glDisable(GLES30.GL_BLEND)
        GLES30.glBindVertexArray(0)
    }

    private fun renderShadow(sc: GlScene, lightVP: FloatArray) {
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, shadowFbo)
        GLES30.glViewport(0, 0, shadowSize, shadowSize)
        GLES30.glClear(GLES30.GL_DEPTH_BUFFER_BIT)
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthMask(true)
        GLES30.glDisable(GLES30.GL_BLEND)
        GLES30.glEnable(GLES30.GL_CULL_FACE)
        GLES30.glCullFace(GLES30.GL_FRONT) // 正面剔除减小 peter-panning/痤疮
        val depth = depthProg ?: return
        depth.use()
        GLES30.glUniformMatrix4fv(depth.loc("uLightVP"), 1, false, lightVP, 0)
        for (item in sc.items) {
            if (!item.visible || !item.material.castShadow || item.material.transparent) continue
            val gpu = gpuMesh(item.mesh) ?: continue
            GLES30.glUniformMatrix4fv(depth.loc("uModel"), 1, false, item.model, 0)
            GLES30.glBindVertexArray(gpu.vao)
            GLES30.glDrawElements(GLES30.GL_TRIANGLES, gpu.indexCount, GLES30.GL_UNSIGNED_INT, 0)
        }
        GLES30.glCullFace(GLES30.GL_BACK)
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
    }

    private fun drawBackground(sc: GlScene, aspect: Float) {
        GLES30.glDisable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthMask(false)
        val bg = bgProg ?: return
        bg.use()
        GLES30.glActiveTexture(GLES30.GL_TEXTURE0)
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, textures.envTexture)
        GLES30.glUniform1i(bg.loc("uEnvMap"), 0)
        val right = camera.right(); val up = camera.up(); val fwd = camera.forward()
        GLES30.glUniform3f(bg.loc("uCamRight"), right.x, right.y, right.z)
        GLES30.glUniform3f(bg.loc("uCamUp"), up.x, up.y, up.z)
        GLES30.glUniform3f(bg.loc("uCamForward"), fwd.x, fwd.y, fwd.z)
        GLES30.glUniform1f(bg.loc("uTanHalfFov"), tan(camera.fovDeg * PI.toFloat() / 360f))
        GLES30.glUniform1f(bg.loc("uAspect"), aspect)
        GLES30.glUniform1f(bg.loc("uDim"), sc.backgroundDim)
        GLES30.glUniform1f(bg.loc("uExposure"), sc.exposure)
        // 空 VAO 绘制全屏三角
        if (bgVao == 0) {
            val ids = IntArray(1)
            GLES30.glGenVertexArrays(1, ids, 0)
            bgVao = ids[0]
        }
        GLES30.glBindVertexArray(bgVao)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        GLES30.glDepthMask(true)
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
    }

    private fun bindCommonUniforms(
        sc: GlScene, view: FloatArray, proj: FloatArray, lightVP: FloatArray, eye: Vec3
    ) {
        GLES30.glUniformMatrix4fv(pbr.loc("uView"), 1, false, view, 0)
        GLES30.glUniformMatrix4fv(pbr.loc("uProj"), 1, false, proj, 0)
        GLES30.glUniformMatrix4fv(pbr.loc("uLightSpace"), 1, false, lightVP, 0)
        GLES30.glUniform3f(pbr.loc("uCamPos"), eye.x, eye.y, eye.z)
        GLES30.glUniform3f(pbr.loc("uDirLightDir"), dirLightDir.x, dirLightDir.y, dirLightDir.z)
        GLES30.glUniform3f(pbr.loc("uDirLightColor"), dirLightColor[0], dirLightColor[1], dirLightColor[2])
        val pl = sc.pointLightPos
        if (pl != null && sc.pointLightIntensity > 0f) {
            val c = hexToLinear(sc.pointLightHex)
            GLES30.glUniform3f(pbr.loc("uPointLightPos"), pl.x, pl.y, pl.z)
            GLES30.glUniform3f(pbr.loc("uPointLightColor"), c[0], c[1], c[2])
            GLES30.glUniform1f(pbr.loc("uPointLightIntensity"), sc.pointLightIntensity)
        } else {
            GLES30.glUniform1f(pbr.loc("uPointLightIntensity"), 0f)
        }
        GLES30.glUniform1f(pbr.loc("uExposure"), sc.exposure)
        if (activePath == GlRenderPath.FULL) {
            GLES30.glUniform1f(pbr.loc("uEnvIntensity"), sc.envIntensity)
            GLES30.glUniform1f(pbr.loc("uTime"), frame.time)
            // 环境与阴影固定在 4/5 号纹理单元；阴影不可用时绑纯白，
            // 避免采样不完整深度纹理把全场压暗
            GLES30.glActiveTexture(GLES30.GL_TEXTURE4)
            GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, textures.envTexture)
            GLES30.glUniform1i(pbr.loc("uEnvMap"), 4)
            GLES30.glActiveTexture(GLES30.GL_TEXTURE5)
            GLES30.glBindTexture(
                GLES30.GL_TEXTURE_2D,
                if (shadowOk) shadowTex else textures.fallbackWhiteId
            )
            GLES30.glUniform1i(pbr.loc("uShadowMap"), 5)
        }
    }

    private fun drawItemSafe(item: DrawItem) {
        if (item in failedItems) return
        try {
            drawItem(item)
        } catch (t: Throwable) {
            failedItems.add(item)
            diagnose("一件仪器绘制失败已跳过（${t.javaClass.simpleName}：${t.message}）")
            GLES30.glEnable(GLES30.GL_CULL_FACE)
            GLES30.glCullFace(GLES30.GL_BACK)
        }
    }

    private fun drawItem(item: DrawItem) {
        val m = item.material
        if (activePath != GlRenderPath.MINIMAL) {
            val set = textures.set(m.texSet)
            GLES30.glActiveTexture(GLES30.GL_TEXTURE0)
            GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, set.albedo)
            GLES30.glUniform1i(pbr.loc("uAlbedoMap"), 0)
            if (activePath == GlRenderPath.FULL) {
                GLES30.glActiveTexture(GLES30.GL_TEXTURE1)
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, set.normal)
                GLES30.glUniform1i(pbr.loc("uNormalMap"), 1)
                GLES30.glActiveTexture(GLES30.GL_TEXTURE2)
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, set.roughness)
                GLES30.glUniform1i(pbr.loc("uRoughMap"), 2)
                GLES30.glActiveTexture(GLES30.GL_TEXTURE3)
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, set.metalness)
                GLES30.glUniform1i(pbr.loc("uMetalMap"), 3)
            }
        }

        GLES30.glUniformMatrix4fv(pbr.loc("uModel"), 1, false, item.model, 0)
        GLES30.glUniformMatrix3fv(pbr.loc("uNormalMat"), 1, false, Mat.normalMatrix(item.model), 0)
        GLES30.glUniform1f(pbr.loc("uUvScale"), m.uvScale)
        GLES30.glUniform3f(pbr.loc("uAlbedo"), m.albedo[0], m.albedo[1], m.albedo[2])
        GLES30.glUniform1f(pbr.loc("uAlpha"), m.alpha)
        if (activePath != GlRenderPath.MINIMAL) {
            GLES30.glUniform1f(pbr.loc("uRoughness"), m.roughness)
        }
        if (activePath == GlRenderPath.FULL) {
            GLES30.glUniform1f(pbr.loc("uMetalness"), m.metalness)
        }
        GLES30.glUniform3f(pbr.loc("uEmissive"), m.emissive[0], m.emissive[1], m.emissive[2])
        GLES30.glUniform1f(pbr.loc("uEmissiveIntensity"), m.emissiveIntensity)
        GLES30.glUniform1f(pbr.loc("uGlass"), if (m.glass) 1f else 0f)
        GLES30.glUniform1f(pbr.loc("uHighlight"), m.highlight)
        if (activePath == GlRenderPath.FULL) {
            GLES30.glUniform1f(
                pbr.loc("uReceiveShadow"),
                if (m.receiveShadow && shadowOk) 1f else 0f
            )
            GLES30.glUniform1f(pbr.loc("uLiquid"), if (m.liquid) 1f else 0f)
        }

        if (m.doubleSided) GLES30.glDisable(GLES30.GL_CULL_FACE)
        else GLES30.glEnable(GLES30.GL_CULL_FACE)
        val gpu = gpuMesh(item.mesh) ?: return
        GLES30.glBindVertexArray(gpu.vao)
        GLES30.glDrawElements(GLES30.GL_TRIANGLES, gpu.indexCount, GLES30.GL_UNSIGNED_INT, 0)
    }

    // ---------------- 粒子（确定性种子模拟） ----------------

    private fun seeded(i: Int, salt: Float): Float {
        val v = sin(i * 127.1f + salt * 311.7f) * 43758.5453f
        return v - floor(v)
    }

    private fun drawParticles(sc: GlScene, viewProj: FloatArray) {
        if (sc.emitters.isEmpty()) return
        var count = 0
        // 先普通混合，后叠加混合：分两批填充
        for (pass in 0..1) {
            val start = count
            for (em in sc.emitters) {
                if ((pass == 1) != em.additive) continue
                count = emitParticles(em, count)
            }
            if (count == start) continue
            uploadAndDrawParticles(start, count - start, viewProj, additive = pass == 1)
        }
    }

    private fun uploadAndDrawParticles(start: Int, n: Int, viewProj: FloatArray, additive: Boolean) {
        val particle = particleProg ?: return
        particle.use()
        GLES30.glUniformMatrix4fv(particle.loc("uViewProj"), 1, false, viewProj, 0)
        val pixelScale = height / (2f * tan(camera.fovDeg * PI.toFloat() / 360f))
        GLES30.glUniform1f(particle.loc("uPixelScale"), pixelScale)
        GLES30.glEnable(GLES30.GL_BLEND)
        if (additive) GLES30.glBlendFunc(GLES30.GL_SRC_ALPHA, GLES30.GL_ONE)
        else GLES30.glBlendFunc(GLES30.GL_SRC_ALPHA, GLES30.GL_ONE_MINUS_SRC_ALPHA)
        GLES30.glDepthMask(false)
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glBindVertexArray(particleVao)
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, particleVbo)
        val buf = particleUploadBuf
        buf.clear()
        buf.put(particleData, start * 9, n * 9); buf.position(0)
        GLES30.glBufferSubData(GLES30.GL_ARRAY_BUFFER, 0, n * 9 * 4, buf)
        GLES30.glDrawArrays(GLES30.GL_POINTS, 0, n)
        GLES30.glDepthMask(true)
    }

    private fun putParticle(
        count: Int, pos: Vec3, hex: Int, alpha: Float, size: Float, kind: Float
    ): Int {
        val budget = if (activePath == GlRenderPath.SIMPLE) {
            min(preset.particleBudget, 1200)
        } else preset.particleBudget
        if (count >= min(maxParticles, budget)) return count
        // 颜色线性化缓存：旧版每粒子分配 FloatArray + pow，数千粒子/帧纯浪费
        if (hex != lastHex) { lastHex = hex; lastHexLinear = hexToLinear(hex) }
        val c = lastHexLinear
        val o = count * 9
        particleData[o] = pos.x; particleData[o + 1] = pos.y; particleData[o + 2] = pos.z
        particleData[o + 3] = c[0]; particleData[o + 4] = c[1]; particleData[o + 5] = c[2]
        particleData[o + 6] = alpha.coerceIn(0f, 1f)
        particleData[o + 7] = size
        particleData[o + 8] = kind
        return count + 1
    }

    private fun emitParticles(em: ParticleEmitter, startCount: Int): Int {
        var count = startCount
        val time = frame.time
        val progress = frame.progress
        val intensity = 0.3f + 0.7f * progress
        val total = max((em.count * intensity * (0.55f + frame.amount / 30f)).toInt(), 4)
        val o = em.origin
        for (i in 0 until total) {
            val r1 = seeded(i, 1f); val r2 = seeded(i, 2f); val r3 = seeded(i, 3f)
            val phase = (time * em.speed * (0.22f + r3 * 0.38f) + r1) % 1f
            var pos = Vec3(
                o.x + (r1 - 0.5f) * 2f * em.spread,
                o.y + phase * em.rise,
                o.z + (r2 - 0.5f) * 2f * em.spread * 0.8f
            )
            var size = em.size * (0.7f + r3 * 0.7f)
            var alpha = 0.85f
            var hex = em.colorHex
            var kind = 0f
            when (em.kind) {
                ParticleKind.BUBBLES -> {
                    kind = 1f
                    pos = Vec3(pos.x, o.y + phase * em.rise, pos.z)
                    size = em.size * (0.5f + phase * 1.1f)
                    alpha = 0.9f - phase * 0.35f
                }
                ParticleKind.PRECIPITATE -> {
                    pos = Vec3(pos.x,
                        if (phase > 0.82f) o.y + r2 * 0.12f else o.y + em.rise * (1f - phase),
                        pos.z)
                    alpha = 0.95f
                }
                ParticleKind.CRYSTALS -> {
                    pos = Vec3(pos.x, o.y + r2 * em.rise * progress, pos.z)
                    size = em.size * (0.5f + progress * r3)
                    alpha = 0.82f + 0.13f * sin(time * 1.6f + i * 1.7f)
                    kind = 2f
                }
                ParticleKind.SPARKS -> {
                    val ang = r1 * 2f * PI.toFloat()
                    pos = Vec3(
                        o.x + cos(ang) * phase * em.spread * 2.2f,
                        o.y + phase * em.rise - phase * phase * em.rise * 1.2f,
                        o.z + sin(ang) * phase * em.spread * 1.7f
                    )
                    alpha = 1f - phase; size = em.size * (1.2f - phase * 0.7f); kind = 2f
                }
                ParticleKind.SMOKE, ParticleKind.STEAM -> {
                    pos = Vec3(pos.x + sin(time * 0.7f + i) * 0.08f * phase,
                        o.y + phase * em.rise, pos.z)
                    size = em.size * (1f + phase * 3.2f)
                    alpha = 0.34f * (1f - phase); kind = 3f
                }
                ParticleKind.MIRROR -> {
                    val ang = r1 * 2f * PI.toFloat()
                    pos = Vec3(o.x + cos(ang) * em.spread, o.y + r2 * em.rise,
                        o.z + sin(ang) * em.spread)
                    alpha = 0.82f + 0.13f * sin(time * 1.8f + i * 2.3f); kind = 2f
                }
                ParticleKind.LAYERS -> {
                    pos = Vec3(pos.x, o.y + if (i % 2 == 0) r2 * em.rise * 0.4f
                        else em.rise * 0.55f + r2 * em.rise * 0.4f, pos.z)
                    hex = if (i % 2 == 0) em.colorHex else em.colorHex2
                    alpha = 0.9f
                }
                ParticleKind.FLAME_COLOR, ParticleKind.FLAME -> {
                    val sway = sin(time * 9f + r1 * 6f) * 0.05f * phase
                    pos = Vec3(o.x + (r1 - 0.5f) * em.spread * (1f - phase * 0.6f) + sway,
                        o.y + phase * em.rise, o.z + (r2 - 0.5f) * em.spread * 0.7f)
                    size = em.size * (1.5f - phase * 0.9f)
                    alpha = 0.75f * (1f - phase)
                    hex = if (phase < 0.35f) em.colorHex2 else em.colorHex
                    kind = 2f
                }
                ParticleKind.BEAM -> {
                    val t = em.target ?: Vec3(o.x + 3f, o.y, o.z)
                    pos = Vec3(
                        o.x + (t.x - o.x) * phase,
                        o.y + (t.y - o.y) * phase + (r2 - 0.5f) * 0.06f,
                        o.z + (t.z - o.z) * phase + (r3 - 0.5f) * 0.06f
                    )
                    alpha = 0.95f; size = em.size * 0.7f; kind = 2f
                }
                ParticleKind.ELECTRONS -> {
                    val t = (time * 0.4f * em.speed + i.toFloat() / max(total, 1)) % 1f
                    val ang = PI.toFloat() * (1f - t)
                    pos = Vec3(o.x + cos(ang) * em.spread, o.y + sin(ang) * em.rise, o.z)
                    alpha = 1f; kind = 2f
                }
                ParticleKind.IONS -> {
                    val t = (time * 0.28f * em.speed + r1) % 1f
                    val toLeft = i % 2 == 0
                    val x = o.x + if (toLeft) em.spread - t * em.spread * 2f
                        else -em.spread + t * em.spread * 2f
                    pos = Vec3(x, o.y + r2 * em.rise, o.z + (r3 - 0.5f) * em.spread)
                    hex = if (toLeft) 0x3B82F6 else 0xEF4444
                    alpha = 0.95f
                }
                ParticleKind.GAS_FLOW -> {
                    val t = em.target ?: Vec3(o.x + 2.5f, o.y, o.z)
                    val ph = (time * 0.3f * em.speed + i.toFloat() / max(total, 1)) % 1f
                    pos = Vec3(
                        o.x + (t.x - o.x) * ph,
                        o.y + (t.y - o.y) * ph + sin(ph * PI.toFloat()) * 0.42f,
                        o.z + (t.z - o.z) * ph
                    )
                    alpha = 0.9f; kind = 1f
                }
                ParticleKind.DRIPS -> {
                    val t = em.target ?: Vec3(o.x, o.y - 0.8f, o.z)
                    val ph = (time * 0.55f * em.speed + r1) % 1f
                    val fall = ph * ph
                    pos = Vec3(o.x, o.y + (t.y - o.y) * fall, o.z)
                    size = em.size * (0.8f + ph * 0.5f)
                    alpha = if (ph > 0.96f) 0f else 0.92f
                    kind = 1f
                }
                ParticleKind.SWIRL -> {
                    val ang = r1 * 2f * PI.toFloat() + time * 1.6f * em.speed
                    val rad = em.spread * (0.25f + r2 * 0.75f)
                    pos = Vec3(o.x + cos(ang) * rad, o.y + phase * em.rise, o.z + sin(ang) * rad * 0.8f)
                    alpha = 0.9f
                }
                ParticleKind.DUST -> {
                    pos = Vec3(pos.x, o.y + r2 * em.rise + sin(time * 0.5f + i) * 0.05f, pos.z)
                    alpha = 0.35f; size = em.size * 0.5f
                }
            }
            count = putParticle(count, pos, hex, alpha, size, kind)
        }
        return count
    }

    // ---------------- 标签广告牌 + 引线 ----------------

    private fun labelTexture(text: String, style: Int, highlighted: Boolean): Pair<Int, Float> {
        val key = "$style|${if (highlighted) 1 else 0}|$text"
        labelTextures[key]?.let { return it }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = if (style == GlLabel.STYLE_ATOM) 64f else 46f
            isFakeBoldText = true
            color = when {
                highlighted -> android.graphics.Color.rgb(20, 16, 4)
                style == GlLabel.STYLE_ATOM -> android.graphics.Color.WHITE
                else -> android.graphics.Color.rgb(240, 253, 250)
            }
            if (style == GlLabel.STYLE_ATOM) {
                setShadowLayer(6f, 0f, 2f, android.graphics.Color.argb(200, 0, 0, 0))
            }
        }
        val textW = paint.measureText(text)
        val padX = if (style == GlLabel.STYLE_ATOM) 10f else 26f
        val padY = if (style == GlLabel.STYLE_ATOM) 8f else 16f
        val w = (textW + padX * 2).toInt().coerceAtLeast(16)
        val h = (paint.textSize + padY * 2).toInt()
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        if (style == GlLabel.STYLE_PILL) {
            val bg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (highlighted) android.graphics.Color.argb(235, 251, 191, 36)
                    else android.graphics.Color.argb(205, 6, 42, 46)
            }
            canvas.drawRoundRect(RectF(1f, 1f, w - 1f, h - 1f), h / 2f, h / 2f, bg)
            val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                this.style = Paint.Style.STROKE; strokeWidth = 2.5f
                color = if (highlighted) android.graphics.Color.argb(255, 245, 158, 11)
                    else android.graphics.Color.argb(160, 94, 234, 212)
            }
            canvas.drawRoundRect(RectF(1.5f, 1.5f, w - 1.5f, h - 1.5f), h / 2f, h / 2f, stroke)
        }
        val fm = paint.fontMetrics
        canvas.drawText(text, padX, h / 2f - (fm.ascent + fm.descent) / 2f, paint)
        val ids = IntArray(1)
        GLES30.glGenTextures(1, ids, 0)
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, ids[0])
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR_MIPMAP_LINEAR)
        val labelPixels = ByteBuffer.allocateDirect(bmp.width * bmp.height * 4)
            .order(ByteOrder.nativeOrder())
        bmp.copyPixelsToBuffer(labelPixels)
        labelPixels.position(0)
        GLES30.glTexImage2D(
            GLES30.GL_TEXTURE_2D, 0, GLES30.GL_RGBA8, bmp.width, bmp.height, 0,
            GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, labelPixels
        )
        GLES30.glGenerateMipmap(GLES30.GL_TEXTURE_2D)
        if (GLES30.glGetError() != GLES30.GL_NO_ERROR) {
            // NPOT 标签在个别驱动上 mipmap 不完整会采样出黑块，退 LINEAR
            GLES30.glTexParameteri(
                GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR
            )
        }
        bmp.recycle()
        val result = ids[0] to (w.toFloat() / h)
        // 标签纹理缓存封顶，防长时间浏览多场景无限增长
        if (labelTextures.size >= 160) {
            val evictIds = labelTextures.values.take(40).map { it.first }.toIntArray()
            GLES30.glDeleteTextures(evictIds.size, evictIds, 0)
            val evictKeys = labelTextures.keys.take(40)
            evictKeys.forEach { labelTextures.remove(it) }
        }
        labelTextures[key] = result
        return result
    }

    private fun drawLabels(sc: GlScene, viewProj: FloatArray) {
        val labels = sc.labels.filter { it.visible }
        if (labels.isEmpty()) return
        val right = camera.right(); val up = camera.up()
        GLES30.glEnable(GLES30.GL_BLEND)
        GLES30.glBlendFunc(GLES30.GL_SRC_ALPHA, GLES30.GL_ONE_MINUS_SRC_ALPHA)
        GLES30.glDepthMask(false)

        // 引线（复用缓冲，容量不足才扩）
        if (lineDataBuf.size < labels.size * 2 * 7) {
            lineDataBuf = FloatArray(labels.size * 2 * 7)
        }
        val lineData = lineDataBuf
        var lineCount = 0
        for (label in labels) {
            val to = label.leaderTo ?: continue
            val c = if (label.highlighted) floatArrayOf(1f, 0.75f, 0.22f, 0.9f)
                else floatArrayOf(0.37f, 0.92f, 0.83f, 0.45f)
            val from = label.anchor - up * (label.heightWorld * 0.55f)
            for (p in listOf(from, to)) {
                val o = lineCount * 7
                lineData[o] = p.x; lineData[o + 1] = p.y; lineData[o + 2] = p.z
                lineData[o + 3] = c[0]; lineData[o + 4] = c[1]; lineData[o + 5] = c[2]; lineData[o + 6] = c[3]
                lineCount++
            }
        }
        val line = lineProg
        if (lineCount > 0 && line != null) {
            line.use()
            GLES30.glUniformMatrix4fv(line.loc("uViewProj"), 1, false, viewProj, 0)
            GLES30.glEnable(GLES30.GL_DEPTH_TEST)
            GLES30.glBindVertexArray(lineVao)
            GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, lineVbo)
            val buf = lineUploadBuf
            buf.clear()
            buf.put(lineData, 0, min(lineCount, 512) * 7); buf.position(0)
            GLES30.glBufferSubData(GLES30.GL_ARRAY_BUFFER, 0, min(lineCount, 512) * 7 * 4, buf)
            GLES30.glLineWidth(1.5f)
            GLES30.glDrawArrays(GLES30.GL_LINES, 0, lineCount)
        }

        val label = labelProg ?: return
        label.use()
        GLES30.glUniformMatrix4fv(label.loc("uViewProj"), 1, false, viewProj, 0)
        GLES30.glUniform1i(label.loc("uTex"), 0)
        GLES30.glUniform1f(label.loc("uAlpha"), 1f)
        GLES30.glActiveTexture(GLES30.GL_TEXTURE0)
        for (label in labels) {
            val (texId, aspect) = labelTexture(label.text, label.style, label.highlighted)
            val halfH = label.heightWorld / 2f
            val halfW = halfH * aspect
            val c = label.anchor
            // 复用四边形缓冲，逐角标量计算（旧版每标签每帧建 listOf/Pair/Vec3）
            val data = labelQuad
            val rx = right.x * halfW; val ry = right.y * halfW; val rz = right.z * halfW
            val ux = up.x * halfH; val uy = up.y * halfH; val uz = up.z * halfH
            fun corner(i: Int, sr: Float, su: Float, u: Float, v: Float) {
                data[i * 5] = c.x + sr * rx + su * ux
                data[i * 5 + 1] = c.y + sr * ry + su * uy
                data[i * 5 + 2] = c.z + sr * rz + su * uz
                data[i * 5 + 3] = u; data[i * 5 + 4] = v
            }
            corner(0, -1f, -1f, 0f, 1f); corner(1, 1f, -1f, 1f, 1f)
            corner(2, 1f, 1f, 1f, 0f); corner(3, -1f, -1f, 0f, 1f)
            corner(4, 1f, 1f, 1f, 0f); corner(5, -1f, 1f, 0f, 0f)
            // 原子标签不被球体遮挡；仪器标签保留深度（被装置挡住更真实）
            if (label.style == GlLabel.STYLE_ATOM) GLES30.glDisable(GLES30.GL_DEPTH_TEST)
            else GLES30.glEnable(GLES30.GL_DEPTH_TEST)
            GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, texId)
            GLES30.glBindVertexArray(labelVao)
            GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, labelVbo)
            val buf = labelUploadBuf
            buf.clear()
            buf.put(data); buf.position(0)
            GLES30.glBufferSubData(GLES30.GL_ARRAY_BUFFER, 0, data.size * 4, buf)
            GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 6)
        }
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthMask(true)
    }
}
