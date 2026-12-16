package com.tifen.chem

import android.content.Context
import android.os.Build
import android.os.PowerManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.tifen.chem.gl3d.MoleculeThumbnails
import com.tifen.chem.gl3d.ObjModelCache
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * 设置与 3D 画质（lane7 防发烫/闪退）：
 * 画质三档（省电/均衡/精细）统一控制纹理分辨率与按需加载、MSAA、渲染分辨率缩放、
 * 程序化网格 LOD、阴影贴图尺寸与更新频率、粒子预算；帧率上限可调；
 * 低功耗模式强制省电参数；过热自动降帧（系统热状态）。设置页同时提供
 * JSON 进度/收藏导入导出、缓存清理与数据概览。
 */
enum class QualityPreset(
    val label: String,
    val textureMaxSize: Int,
    val msaaSamples: Int,
    val renderScale: Float,
    val shadowSize: Int,
    val shadowEveryFrames: Int,
    val particleBudget: Int,
    val lodFactor: Float,
    val anisotropy: Float,
    val textureCacheSets: Int,
    val defaultFpsCap: Int,
    val description: String
) {
    // vivo X100 等机型点 3D 闪退修复（2026-12-15）：默认均衡降一档负荷——
    // 无 MSAA、渲染 80%、阴影 512；精细档纹理 2048 但 MSAA 封顶 2×、阴影 1024、
    // 帧率封顶 60。纹理缓存上限只约束非当前场景套，场景内材质钉住不淘汰，
    // 避免旧版缓存 6 套 < 场景 8~12 套时每帧删/重解码贴图的抖动与 OOM。
    POWER_SAVER(
        "省电", 512, 0, 0.65f, 512, 4, 1200, 0.45f, 2f, 4, 30,
        "画面更简洁、更凉快省电，适合长时间看 3D"
    ),
    BALANCED(
        "均衡", 1024, 0, 0.80f, 512, 2, 2500, 0.7f, 4f, 8, 60,
        "清晰与省电兼顾，推荐日常使用"
    ),
    FINE(
        "精细", 2048, 2, 0.92f, 1024, 1, 5000, 1.0f, 8f, 8, 60,
        "画面最细腻，更耗电、更容易发热"
    )
}

/** 外观三档：跟随系统（默认）/ 浅色 / 深色。3D 舞台恒为深色，不受影响。 */
enum class AppearanceMode(val label: String) {
    SYSTEM("跟随系统"), LIGHT("浅色"), DARK("深色")
}

object AppSettings {
    private const val PREFS = "chem_settings"

    var appearance by mutableStateOf(AppearanceMode.SYSTEM)
        private set
    /** 动态取色（Android 12+ 可选，默认关）：主色跟随系统壁纸。 */
    var dynamicColor by mutableStateOf(false)
        private set
    /**
     * 本次运行安全模式：GL 初始化/绘制抛错后置位，effectivePreset 强制省电档，
     * 重试时以最低负荷重建表面，避免同一负荷反复闪退。不持久化。
     */
    @Volatile var sessionSafeMode: Boolean = false

    var preset by mutableStateOf(QualityPreset.BALANCED)
        private set
    /** 0 = 跟随画质预设；否则 30/60/90/120 */
    var fpsCapOverride by mutableIntStateOf(0)
        private set
    var lowPowerMode by mutableStateOf(false)
        private set
    var thermalAutoDegrade by mutableStateOf(true)
        private set
    private var appContext: Context? = null

    fun init(context: Context) {
        appContext = context.applicationContext
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        preset = QualityPreset.entries.firstOrNull {
            it.name == prefs.getString("preset", null)
        } ?: QualityPreset.BALANCED
        fpsCapOverride = prefs.getInt("fpsCap", 0)
        lowPowerMode = prefs.getBoolean("lowPower", false)
        thermalAutoDegrade = prefs.getBoolean("thermalDegrade", true)
        appearance = AppearanceMode.entries.firstOrNull {
            it.name == prefs.getString("appearance", null)
        } ?: AppearanceMode.SYSTEM
        dynamicColor = prefs.getBoolean("dynamicColor", false)
        // 旧版存的 90/120fps 覆盖一律钳到 60（帧率封顶，防发烫与驱动过载）
        if (fpsCapOverride > 60) fpsCapOverride = 60
    }

    private fun persist() {
        appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)?.edit()
            ?.putString("preset", preset.name)
            ?.putInt("fpsCap", fpsCapOverride)
            ?.putBoolean("lowPower", lowPowerMode)
            ?.putBoolean("thermalDegrade", thermalAutoDegrade)
            ?.putString("appearance", appearance.name)
            ?.putBoolean("dynamicColor", dynamicColor)
            ?.apply()
    }

    fun updatePreset(value: QualityPreset) { preset = value; persist() }
    fun updateAppearance(value: AppearanceMode) { appearance = value; persist() }
    fun updateDynamicColor(value: Boolean) { dynamicColor = value; persist() }
    fun setFpsCap(value: Int) { fpsCapOverride = value; persist() }
    fun setLowPower(value: Boolean) { lowPowerMode = value; persist() }
    fun updateThermalAutoDegrade(value: Boolean) { thermalAutoDegrade = value; persist() }

    /** 实际生效画质：低功耗模式强制省电档。 */
    fun effectivePreset(): QualityPreset =
        if (lowPowerMode || sessionSafeMode) QualityPreset.POWER_SAVER else preset

    /** 实际帧率上限：低功耗 30；否则手动覆盖优先，再跟随预设。 */
    fun effectiveFpsCap(): Int = when {
        lowPowerMode || sessionSafeMode -> 30
        fpsCapOverride > 0 -> fpsCapOverride
        else -> preset.defaultFpsCap
    }.coerceAtMost(60)

    /**
     * 过热自动降帧系数：系统热状态 moderate 以上时把帧率上限减半/降至 20，
     * 避免持续发烫与系统杀进程。无热状态 API 时返回原上限。
     */
    fun fpsCapWithThermal(context: Context): Int {
        val cap = effectiveFpsCap()
        if (!thermalAutoDegrade || Build.VERSION.SDK_INT < 29) return cap
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            ?: return cap
        return when (pm.currentThermalStatus) {
            PowerManager.THERMAL_STATUS_SEVERE,
            PowerManager.THERMAL_STATUS_CRITICAL,
            PowerManager.THERMAL_STATUS_EMERGENCY,
            PowerManager.THERMAL_STATUS_SHUTDOWN -> minOf(cap, 20)
            PowerManager.THERMAL_STATUS_MODERATE -> minOf(cap, 30)
            else -> cap
        }
    }

    fun exportJson(): JSONObject = JSONObject()
        .put("preset", preset.name)
        .put("fpsCap", fpsCapOverride)
        .put("lowPower", lowPowerMode)
        .put("thermalDegrade", thermalAutoDegrade)
        .put("appearance", appearance.name)
        .put("dynamicColor", dynamicColor)

    fun importJson(obj: JSONObject): Boolean {
        val p = QualityPreset.entries.firstOrNull { it.name == obj.optString("preset") }
            ?: return false
        preset = p
        fpsCapOverride = obj.optInt("fpsCap", 0).let {
            if (it in listOf(0, 30, 60)) it else 0
        }
        appearance = AppearanceMode.entries.firstOrNull {
            it.name == obj.optString("appearance")
        } ?: AppearanceMode.SYSTEM
        dynamicColor = obj.optBoolean("dynamicColor", false)
        lowPowerMode = obj.optBoolean("lowPower", false)
        thermalAutoDegrade = obj.optBoolean("thermalDegrade", true)
        persist()
        return true
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SettingsScreen(navigate: (Route) -> Unit) {
    val context = LocalContext.current
    var message by remember { mutableStateOf("") }
    var confirmClear by remember { mutableStateOf("") } // favorites / progress / cache

    val exportLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/json")
    ) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        message = try {
            context.contentResolver.openOutputStream(uri)?.use { out ->
                out.write(BackupManager.exportJson().toByteArray(Charsets.UTF_8))
            } ?: throw IllegalStateException("无法打开导出文件")
            "已导出备份：收藏 ${Favorites.totalCount()} 条 · 例题进度 ${ProgressStore.records.size} 题 · 含画质设置"
        } catch (e: Exception) {
            "导出失败：${e.message}"
        }
    }
    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        message = try {
            val text = context.contentResolver.openInputStream(uri)?.use {
                it.readBytes().toString(Charsets.UTF_8)
            } ?: throw IllegalStateException("无法读取所选文件")
            val summary = BackupManager.importJson(text)
            val dateText = if (summary.exportedAt > 0) {
                "（备份导出于 " + SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.CHINA)
                    .format(Date(summary.exportedAt)) + "）"
            } else ""
            "导入合并完成$dateText：新增收藏 ${summary.favoritesAdded} 条 · " +
                "例题进度共 ${summary.progressQuestions} 题" +
                if (summary.settingsApplied) " · 画质设置已应用" else ""
        } catch (e: Exception) {
            "导入失败：${e.message}"
        }
    }

    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("设置", "外观 · 3D 画质 · 进度备份 · 收藏与数据") }
        item {
            SettingsCard("外观") {
                Text(
                    "跟随系统为默认；浅色/深色立即生效并记住。3D 实验舞台保持深色，仪器与粒子更醒目。",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp
                )
                Spacer(Modifier.height(10.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    AppearanceMode.entries.forEach { mode ->
                        ToggleChip(mode.label, AppSettings.appearance == mode) {
                            AppSettings.updateAppearance(mode)
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
                SettingSwitchRow(
                    "动态取色",
                    if (Build.VERSION.SDK_INT >= 31)
                        "主色跟随系统壁纸（安卓动态取色），关闭用化境青绿"
                    else "需要 Android 12 或更高版本",
                    AppSettings.dynamicColor
                ) { if (Build.VERSION.SDK_INT >= 31) AppSettings.updateDynamicColor(it) }
            }
        }
        if (message.isNotBlank()) {
            item {
                PressableCard(onClick = {}, corner = 18, contentPadding = PaddingValues(16.dp)) {
                    Text(message, color = Palette.Mint, fontSize = 14.sp, lineHeight = 21.sp,
                        fontWeight = FontWeight.Bold)
                }
            }
        }
        item {
            SettingsCard("3D 画质与发热控制") {
                Text(
                    "画质越高画面越细腻，也更耗电、更容易发热；" +
                        "切换后新打开的 3D 装置生效。",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp
                )
                Spacer(Modifier.height(10.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    QualityPreset.entries.forEach { p ->
                        ToggleChip(p.label, AppSettings.preset == p) { AppSettings.updatePreset(p) }
                    }
                }
                Spacer(Modifier.height(8.dp))
                Text(AppSettings.preset.description, color = Palette.Faint,
                    fontSize = 12.sp, lineHeight = 17.sp)
                Spacer(Modifier.height(14.dp))
                Text("流畅度上限", color = Palette.TextMain, fontSize = 14.sp,
                    fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(8.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip("跟随画质", AppSettings.fpsCapOverride == 0) {
                        AppSettings.setFpsCap(0)
                    }
                    listOf(30, 60).forEach { fps ->
                        ToggleChip("${fps} 帧/秒", AppSettings.fpsCapOverride == fps) {
                            AppSettings.setFpsCap(fps)
                        }
                    }
                }
                Spacer(Modifier.height(14.dp))
                SettingSwitchRow(
                    "低功耗模式",
                    "强制省电画质，长时间看 3D 更凉快",
                    AppSettings.lowPowerMode
                ) { AppSettings.setLowPower(it) }
                SettingSwitchRow(
                    "过热自动降帧",
                    "手机发热时自动降低流畅度，避免烫手与闪退",
                    AppSettings.thermalAutoDegrade
                ) { AppSettings.updateThermalAutoDegrade(it) }
                Spacer(Modifier.height(6.dp))
                Text(
                    "当前生效：${AppSettings.effectivePreset().label}画质 · " +
                        "流畅度上限 ${AppSettings.effectiveFpsCap()} 帧/秒" +
                        if (AppSettings.lowPowerMode) "（低功耗）" else "",
                    color = Palette.Teal, fontSize = 13.sp, fontWeight = FontWeight.Bold
                )
            }
        }
        item {
            SettingsCard("进度与收藏 · 备份") {
                Text(
                    "收藏（实验 ${Favorites.experiments.size} · 方程式 ${Favorites.reactions.size} · " +
                        "化合物 ${Favorites.compounds.size} · 专题 ${Favorites.topics.size} · " +
                        "公式 ${Favorites.formulas.size}）与例题进度（已答 ${ProgressStore.attemptedCount} 题 · " +
                        "答对 ${ProgressStore.correctCount} 题 · 查看解答 ${ProgressStore.viewedCount} 题）" +
                        "可导出为备份文件，换机/重装后导入合并恢复（不覆盖现有数据）。",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 20.sp
                )
                Spacer(Modifier.height(12.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip("导出备份", true) {
                        val name = "chemx-backup-" +
                            SimpleDateFormat("yyyyMMdd-HHmm", Locale.CHINA).format(Date()) + ".json"
                        exportLauncher.launch(name)
                    }
                    ToggleChip("导入备份并合并", false) {
                        importLauncher.launch(arrayOf("application/json", "text/plain", "*/*"))
                    }
                    ToggleChip("我的收藏", false) { navigate(Route.Favorites) }
                }
            }
        }
        item {
            SettingsCard("存储与缓存") {
                Text(
                    "3D 模型与分子图片会缓存，下次打开更快；" +
                        "存储紧张或模型显示异常时可手动清理，下次打开会自动重新加载。",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 20.sp
                )
                Spacer(Modifier.height(12.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip("清理缓存", false) {
                        ObjModelCache.clear()
                        MoleculeThumbnails.clear()
                        message = "缓存已清理，下次打开 3D 时重新加载"
                    }
                }
            }
        }
        item {
            SettingsCard("数据管理") {
                Text("清空操作不可恢复，建议先导出备份。点一次进入确认，再点一次执行。",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
                Spacer(Modifier.height(12.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ToggleChip(
                        if (confirmClear == "favorites") "确认清空全部收藏？" else "清空全部收藏",
                        confirmClear == "favorites"
                    ) {
                        if (confirmClear == "favorites") {
                            Favorites.clearAll(); confirmClear = ""
                            message = "全部收藏已清空"
                        } else confirmClear = "favorites"
                    }
                    ToggleChip(
                        if (confirmClear == "progress") "确认清空例题进度？" else "清空例题进度",
                        confirmClear == "progress"
                    ) {
                        if (confirmClear == "progress") {
                            ProgressStore.clearAll(); confirmClear = ""
                            message = "例题进度已清空"
                        } else confirmClear = "progress"
                    }
                }
            }
        }
        item {
            SettingsCard("关于化境ChemX") {
                Text(
                    "高中化学：${ChemData.compounds.size} 种化合物 · ${ChemData.experiments.size} 个实验 · " +
                        "${ChemData.reactions.size} 条方程式（含离子方程式）· " +
                        "${ChemData.knowledge.sumOf { it.points.size }} 个考点。例题离线可用。",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 20.sp
                )
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@Composable
private fun SettingsCard(title: String, content: @Composable () -> Unit) {
    PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
        Column {
            Text(title, color = Palette.Mint, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold)
            Spacer(Modifier.height(10.dp))
            content()
        }
    }
}

@Composable
private fun SettingSwitchRow(
    title: String, subtitle: String, checked: Boolean, onChange: (Boolean) -> Unit
) {
    Row(
        Modifier.fillMaxWidth().padding(vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(Modifier.weight(1f)) {
            Text(title, color = Palette.TextMain, fontSize = 14.sp, fontWeight = FontWeight.Bold)
            Text(subtitle, color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp)
        }
        ToggleChip(if (checked) "开" else "关", checked) { onChange(!checked) }
    }
}
