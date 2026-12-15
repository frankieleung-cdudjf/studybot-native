package com.tifen.chem.gl3d

import com.tifen.chem.Vec3

/**
 * PBR 材质。texSet 对应 assets/textures3d/<texSet>_{albedo,normal,roughness,metalness}.png，
 * 资产缺失时回退到纯色（albedo 色调 + 粗糙度/金属度标量），不崩溃。
 * albedo/emissive 为线性 RGB。
 */
class GlMaterial(
    val texSet: String? = null,
    var albedo: FloatArray = floatArrayOf(1f, 1f, 1f),
    val alpha: Float = 1f,
    val roughness: Float = 0.5f,
    val metalness: Float = 0f,
    val emissive: FloatArray = floatArrayOf(0f, 0f, 0f),
    var emissiveIntensity: Float = 0f,
    val transparent: Boolean = false,
    val doubleSided: Boolean = false,
    /** 玻璃：菲涅尔增强 alpha 与环境反射，背面/正面两遍绘制 */
    val glass: Boolean = false,
    /** 液体：次表面散射近似（wrap diffuse） */
    val liquid: Boolean = false,
    val uvScale: Float = 1f,
    var depthWrite: Boolean = true,
    var castShadow: Boolean = true,
    val receiveShadow: Boolean = true,
    /** 高亮脉冲强度（步骤引导当前仪器），由帧状态驱动 */
    var highlight: Float = 0f
) {
    fun copy(
        texSet: String? = this.texSet, albedo: FloatArray = this.albedo, alpha: Float = this.alpha,
        roughness: Float = this.roughness, metalness: Float = this.metalness,
        emissive: FloatArray = this.emissive, emissiveIntensity: Float = this.emissiveIntensity,
        transparent: Boolean = this.transparent, doubleSided: Boolean = this.doubleSided,
        glass: Boolean = this.glass, liquid: Boolean = this.liquid, uvScale: Float = this.uvScale,
        depthWrite: Boolean = this.depthWrite, castShadow: Boolean = this.castShadow,
        receiveShadow: Boolean = this.receiveShadow
    ): GlMaterial = GlMaterial(texSet, albedo, alpha, roughness, metalness, emissive,
        emissiveIntensity, transparent, doubleSided, glass, liquid, uvScale, depthWrite,
        castShadow, receiveShadow)

    companion object {
        fun ofHex(
            hex: Int, roughness: Float = 0.5f, metalness: Float = 0f, alpha: Float = 1f,
            texSet: String? = null, transparent: Boolean = false, glass: Boolean = false,
            liquid: Boolean = false, doubleSided: Boolean = false, uvScale: Float = 1f,
            castShadow: Boolean = true, depthWrite: Boolean = true
        ): GlMaterial = GlMaterial(
            texSet = texSet, albedo = hexToLinear(hex), alpha = alpha,
            roughness = roughness, metalness = metalness, transparent = transparent,
            glass = glass, liquid = liquid, doubleSided = doubleSided, uvScale = uvScale,
            castShadow = castShadow, depthWrite = depthWrite
        )

        /** 贴图材质：色调近白让贴图主导，标量与贴图相乘 */
        fun textured(
            texSet: String, tintHex: Int = 0xFFFFFF, roughness: Float = 1f, metalness: Float = 1f,
            alpha: Float = 1f, uvScale: Float = 1f, transparent: Boolean = false,
            glass: Boolean = false, doubleSided: Boolean = false, castShadow: Boolean = true,
            depthWrite: Boolean = true, liquid: Boolean = false
        ): GlMaterial = GlMaterial(
            texSet = texSet, albedo = hexToLinear(tintHex), alpha = alpha,
            roughness = roughness, metalness = metalness, transparent = transparent,
            glass = glass, liquid = liquid, doubleSided = doubleSided, uvScale = uvScale,
            castShadow = castShadow, depthWrite = depthWrite
        )

        fun emissiveOf(hex: Int, intensity: Float, alpha: Float = 1f, transparent: Boolean = false): GlMaterial =
            GlMaterial(
                albedo = hexToLinear(hex), alpha = alpha, roughness = 0.4f,
                emissive = hexToLinear(hex), emissiveIntensity = intensity,
                transparent = transparent, depthWrite = !transparent, castShadow = false
            )
    }
}

/** 场景中的一个可绘制对象 */
class DrawItem(
    val mesh: MeshData,
    val material: GlMaterial,
    var model: FloatArray,
    /** 所属仪器序号（步骤高亮/标签联动），-1 为环境 */
    val compId: Int = -1,
    /** 动态标签：liquid/flame/needle/selected 等，帧回调按此调整 */
    val tag: String = ""
) {
    var visible: Boolean = true
    /** 透明排序用的世界中心（构建时给定） */
    var sortCenter: Vec3 = Vec3(0f, 0f, 0f)
    /** 透明排序偏置：正值先画（液体），负值后画（玻璃外壁） */
    var sortBias: Float = 0f
    /** 每帧排序距离缓存（引擎写入，避免每帧 Vec3 分配） */
    var sortDist: Float = 0f
}

/** 广告牌文字标签（仪器名/元素符号），纹理由引擎按文字生成并缓存 */
class GlLabel(
    val text: String,
    var anchor: Vec3,
    val heightWorld: Float = 0.24f,
    val style: Int = STYLE_PILL,
    val compId: Int = -1,
    /** 引线终点（仪器本体），null 不画引线 */
    var leaderTo: Vec3? = null
) {
    var visible: Boolean = true
    var highlighted: Boolean = false
    companion object {
        const val STYLE_PILL = 0   // 深色药丸底 + 白字（仪器标注）
        const val STYLE_ATOM = 1   // 无底元素符号（分子）
    }
}

enum class ParticleKind {
    BUBBLES, PRECIPITATE, CRYSTALS, SPARKS, SMOKE, MIRROR, LAYERS,
    FLAME_COLOR, BEAM, ELECTRONS, IONS, GAS_FLOW, FLAME, STEAM, DRIPS, SWIRL, DUST
}

/**
 * 粒子发射器（确定性种子模拟：位置是 time 的纯函数，可拖动进度/暂停不乱跳）。
 * origin 为世界坐标；spread 为扩散半径；rise 为上升高度。
 */
class ParticleEmitter(
    val kind: ParticleKind,
    var origin: Vec3,
    val count: Int = 60,
    val spread: Float = 0.45f,
    val rise: Float = 1.1f,
    val colorHex: Int = 0xFFFFFF,
    val colorHex2: Int = 0xFFFFFF,
    val size: Float = 0.045f,
    val additive: Boolean = false,
    /** GAS_FLOW/DRIPS 的终点 */
    var target: Vec3? = null,
    val speed: Float = 1f
)

/** 每帧由 Compose 状态注入的动画参数 */
class GlFrameState {
    var time: Float = 0f
    var progress: Float = 0.15f
    var amount: Float = 15f
    var activeIndex: Int = -1
    var showLabels: Boolean = true
    var liquidHex: Int = 0x14B8A6
    var heating: Boolean = false
    var playing: Boolean = false
}

/**
 * 一个完整 3D 场景：静态几何 + 动态回调（液面升降/火焰抖动/指针/高亮）+ 粒子 + 标签。
 * onFrame 在 GL 线程每帧调用，只改 DrawItem 的 model/material/visible，不要增删 items。
 */
class GlScene(val name: String) {
    val items = ArrayList<DrawItem>()
    val labels = ArrayList<GlLabel>()
    val emitters = ArrayList<ParticleEmitter>()
    var onFrame: ((GlFrameState, GlScene) -> Unit)? = null
    /** 点光源（火焰/灯）世界位置与颜色，null 表示无 */
    var pointLightPos: Vec3? = null
    var pointLightHex: Int = 0xFF9A3C
    var pointLightIntensity: Float = 0f
    /** 阴影相机覆盖半径 */
    var shadowRadius: Float = 5.5f
    var shadowCenter: Vec3 = Vec3(0f, 0f, 0f)
    /** 环境光强度与曝光 */
    var envIntensity: Float = 0.85f
    var exposure: Float = 1.12f
    var backgroundDim: Float = 0.55f

    fun add(mesh: MeshData, material: GlMaterial, model: FloatArray, compId: Int = -1,
            tag: String = "", sortCenter: Vec3 = Vec3(0f, 0f, 0f)): DrawItem {
        val item = DrawItem(mesh, material, model, compId, tag)
        item.sortCenter = sortCenter
        items.add(item)
        return item
    }
}
