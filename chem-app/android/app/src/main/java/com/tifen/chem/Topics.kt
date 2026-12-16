package com.tifen.chem

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.abs
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.pow

/**
 * 专题精讲：价电子 / 晶体与金刚石 / 化学平衡 / 有机化学 / 复杂计算。
 * 数据表若提供 topics 可选字段则通用渲染其 sections（与内置同 id 时数据在前、内置互动保留）；
 * 无数据时用内置精选内容兜底，保证每个专题都有完整内容与互动工具、无空页。
 */
object BuiltinTopics {
    val all: List<ChemTopic> = listOf(
        ChemTopic(
            "valence", "价电子与原子结构", "电子排布 · 轨道表示式 · 价层电子对互斥 · 杂化",
            listOf(
                TopicSection(
                    "电子排布三原则",
                    "能量最低原理（先填低能级）、泡利原理（一个轨道最多容纳 2 个自旋相反的电子）、洪特规则（等价轨道先分占、自旋平行）。能级顺序：1s<2s<2p<3s<3p<4s<3d<4p<5s<4d<5p<6s<4f<5d<6p。",
                    listOf(
                        "主族元素价电子=最外层电子数=主族序数；过渡金属价电子含 (n−1)d 电子，如 Fe 价电子 8 个（3d⁶4s²）",
                        "半充满/全充满更稳定：Cr 为 [Ar]3d⁵4s¹、Cu 为 [Ar]3d¹⁰4s¹，不是 3d⁴4s²/3d⁹4s²",
                        "离子电子排布先失最外层：Fe²⁺ 为 [Ar]3d⁶，Fe³⁺ 为 [Ar]3d⁵（半充满，较稳定）",
                        "基态原子未成对电子数：O 有 2 个、N 有 3 个（洪特规则）、Fe 有 4 个"
                    )
                ),
                TopicSection(
                    "价层电子对互斥（VSEPR）判构型",
                    "价层电子对数 = σ 键数 + 孤电子对数。孤电子对数 = (中心原子价电子数 − 配位原子共用电子数)/2（氧族配位时按 0 计、卤素按 1 计）。",
                    listOf(
                        "CH₄：4 对、无孤对 → 正四面体 109°28′，sp³ 杂化",
                        "NH₃：4 对、1 孤对 → 三角锥 107°，sp³ 杂化",
                        "H₂O：4 对、2 孤对 → V 形 104.5°，sp³ 杂化（孤对越多键角越小）",
                        "CO₂：2 对、无孤对 → 直线形 180°，sp 杂化；BF₃：3 对 → 平面三角形 120°，sp²",
                        "SO₂：3 对、1 孤对 → V 形约 119°，sp² 杂化"
                    ),
                    listOf(CompoundReaction("CH₄+2O₂=CO₂+2H₂O", "点燃", "正四面体分子燃烧"))
                ),
                TopicSection(
                    "电负性与键的极性",
                    "电负性 F 最大（3.98），同周期左→右增大、同主族上→下减小。电负性差越大键极性越强；分子极性还要看空间构型是否对称（CO₂ 键极性但分子非极性，H₂O 分子极性）。",
                    listOf(
                        "判断酸性：非羟基氧越多酸性越强，如 HClO₄>H₂SO₄>H₃PO₄",
                        "氢键：N、O、F 与 H 形成，使 HF、NH₃、H₂O 沸点反常高，冰密度小于水",
                        "等电子体结构相似：CO 与 N₂、CO₂ 与 N₂O、CH₄ 与 NH₄⁺"
                    )
                )
            )
        ),
        ChemTopic(
            "crystal", "晶体与金刚石", "四类晶体 · 晶胞均摊法 · 金刚石/石墨/SiO₂ 对比",
            listOf(
                TopicSection(
                    "四类晶体对比",
                    "分子晶体（范德华力/氢键，熔沸点低）、离子晶体（离子键，熔融导电）、共价晶体（共价键网络，熔沸点高、硬度大）、金属晶体（金属键，导电导热延展）。",
                    listOf(
                        "熔沸点一般：共价晶体>离子晶体>分子晶体；同类分子晶体相对分子质量越大熔沸点越高（有氢键者反常）",
                        "导电：金属晶体固态导电；离子晶体固态不导电、熔融或溶于水导电；共价晶体一般不导电（石墨例外）",
                        "石墨是混合晶体：层内共价键+大 π 键导电，层间范德华力使质软可作润滑剂"
                    )
                ),
                TopicSection(
                    "金刚石为什么硬而石墨为什么软",
                    "金刚石中每个碳以 sp³ 杂化与 4 个碳形成共价键，构成三维网状结构，键角 109°28′，最小碳环为 6 元环（椅式）。石墨碳为 sp² 杂化，层内形成平面六边形与大 π 键，层间靠范德华力结合，易滑动。",
                    listOf(
                        "金刚石晶胞：碳原子面心立方+4 个位于体内，晶胞含 8 个碳原子",
                        "SiO₂ 与金刚石结构相似：每个 Si 连 4 个 O、每个 O 连 2 个 Si，Si:O=1:2",
                        "干冰（CO₂ 分子晶体）每个分子周围有 12 个紧邻分子；冰中每个水分子周围 4 个水分子（氢键四面体）"
                    ),
                    listOf(CompoundReaction("C+O₂=CO₂", "点燃", "金刚石与石墨燃烧产物相同，ΔH 不同可判稳定性"))
                ),
                TopicSection(
                    "晶胞均摊法",
                    "顶角原子被 8 个晶胞共用计 \\frac{1}{8}，棱上计 \\frac{1}{4}，面心计 \\frac{1}{2}，体心计 1。NaCl 晶胞 Na⁺、Cl⁻ 各 4 个；CsCl 晶胞各 1 个；CaF₂ 晶胞 Ca²⁺ 4 个、F⁻ 8 个；金属面心立方（Cu）4 个、体心立方（Fe）2 个。",
                    listOf(
                        "密度计算：ρ = \\frac{晶胞内粒子总质量}{晶胞体积}，注意单位换算 1 pm=10⁻¹⁰ cm",
                        "配位数：NaCl 6:6、CsCl 8:8、CaF₂ 中 Ca²⁺ 配位 8、F⁻ 配位 4、ZnS 4:4",
                        "空隙填充：ZnS 中 Zn²⁺ 填一半四面体空隙，CaF₂ 中 F⁻ 填全部四面体空隙"
                    )
                )
            )
        ),
        ChemTopic(
            "equilibrium", "化学平衡", "勒夏特列 · 平衡常数 K 与 Q · 转化率 · 等效平衡",
            listOf(
                TopicSection(
                    "勒夏特列原理",
                    "改变影响平衡的一个条件，平衡向减弱这种改变的方向移动。升温向吸热方向、加压向气体分子数减小方向、增大反应物浓度向正反应方向；催化剂不改变平衡位置。",
                    listOf(
                        "恒容充入惰性气体：各组分浓度不变，平衡不移动；恒压充入惰性气体：体积增大，平衡向气体分子数增大方向移动",
                        "合成氨：升温速率快但转化率低，工业取 400~500 ℃、10~30 MPa 并及时分离氨",
                        "NO₂ 平衡球：升温颜色变深（2NO₂⇌N₂O₄ 逆向），降温颜色变浅"
                    ),
                    listOf(
                        CompoundReaction("N₂+3H₂⇌2NH₃", "高温高压催化剂", "ΔH<0"),
                        CompoundReaction("2NO₂⇌N₂O₄", "", "ΔH<0，红棕色⇌无色")
                    )
                ),
                TopicSection(
                    "平衡常数 K 与浓度商 Q",
                    "K 只与温度有关。Q<K 平衡正向移动，Q=K 达平衡，Q>K 逆向移动。固体与纯液体不写入表达式；K 表达式与方程式书写形式对应（系数加倍 K 变为平方，逆反应 K 取倒数）。",
                    listOf(
                        "K>10⁵ 认为反应基本完全；K 越大正向进行程度越大",
                        "转化率 α=已转化的量/起始量；增大一种反应物浓度，另一种反应物转化率提高、自身转化率降低",
                        "三段式列量时注意单位统一（mol 或 mol·L⁻¹），恒容时可用物质的量代替浓度算 K"
                    )
                ),
                TopicSection(
                    "等效平衡与图像",
                    "恒温恒容：投料按化学计量数比换算到同一边后相同即等效；恒温恒压：换算后比例相同即等效。图像题先看拐点（达平衡时刻）再看平台（平衡量），速率曲线斜率大者先达平衡。",
                    listOf(
                        "先拐先平数值大：温度高/压强大的曲线先达平衡",
                        "定一议二：多变量图像固定一个变量比较另一个",
                        "电离平衡、水解平衡、沉淀溶解平衡都服从勒夏特列原理，K 分别为 Ka/Kb、Kh、Ksp"
                    )
                )
            )
        ),
        ChemTopic(
            "organic", "有机化学", "官能团 · 反应类型 · 同分异构 · 合成路线",
            listOf(
                TopicSection(
                    "官能团决定性质",
                    "碳碳双键/三键（加成、氧化、聚合）、羟基（与 Na 反应、催化氧化、酯化、消去）、醛基（银镜、与新制 Cu(OH)₂）、羧基（酸性、酯化）、酯基（水解）、卤素原子（水解、消去）、氨基（碱性）、酚羟基（弱酸性、溴代显色）。",
                    listOf(
                        "醇催化氧化：伯醇→醛、仲醇→酮、叔醇不能催化氧化；乙醇消去 170 ℃ 成乙烯、140 ℃ 成乙醚",
                        "酸性强弱：羧酸>碳酸>苯酚；乙醇、水、苯酚与 Na 反应速率：水>苯酚>乙醇",
                        "检验醛基前若在酸性水解液中，须先加 NaOH 中和至碱性"
                    ),
                    listOf(
                        CompoundReaction("CH₃CH₂OH=CH₂=CH₂↑+H₂O", "浓硫酸加热", "170 ℃消去"),
                        CompoundReaction("CH₃COOH+CH₃CH₂OH⇌CH₃COOCH₂CH₃+H₂O", "浓硫酸加热", "酯化（取代）"),
                        CompoundReaction("C₆H₅OH+3Br₂=C₆H₂Br₃OH↓+3HBr", "", "苯酚检验：白色沉淀")
                    )
                ),
                TopicSection(
                    "五大反应类型",
                    "取代（卤代、硝化、酯化、水解）、加成（双键/三键/苯环加 H₂）、消去（醇/卤代烃）、氧化（燃烧、酸性 KMnO₄、催化氧化、银镜）、还原（加氢）。聚合分加聚（单体含双键）与缩聚（失小分子）。",
                    listOf(
                        "苯易取代难加成：溴代用液溴+FeBr₃、硝化用浓硫酸+浓硝酸 50~60 ℃",
                        "甲烷光照卤代是取代、乙烯使溴水褪色是加成——鉴别烷烃与烯烃的关键",
                        "油脂皂化是碱性水解；蛋白质盐析可逆、变性不可逆"
                    )
                ),
                TopicSection(
                    "同分异构与合成路线",
                    "先数碳链异构再移官能团位置，最后看官能团异构（如醇与醚、醛与酮、羧酸与酯、烯烃与环烷烃）。核磁共振氢谱峰组数=等效氢种类。合成路线逆推：目标官能团←前体官能团，保护易氧化基团时先转化再还原。",
                    listOf(
                        "烷烃同分异构：C₄ 2 种、C₅ 3 种、C₆ 5 种、C₇ 9 种、C₈ 18 种",
                        "一氯代物种类=等效氢种类；二氯代物用定一移一法",
                        "芳香族：苯环上二取代邻、间、对 3 种；三取代同基团 3 种"
                    )
                )
            )
        ),
        ChemTopic(
            "calculation", "复杂计算", "守恒法 · 十字交叉 · 差量法 · 极值法 · 图像计算",
            listOf(
                TopicSection(
                    "守恒法（最快）",
                    "质量守恒、元素守恒、电荷守恒、电子得失守恒。氧化还原计算只抓电子转移：氧化剂得电子总数=还原剂失电子总数，不必写全方程式。",
                    listOf(
                        "电荷守恒：溶液中阳离子电荷总量=阴离子电荷总量，判离子浓度大小与共存",
                        "物料守恒与质子守恒：Na₂CO₃ 溶液中 c(Na⁺)=2[c(CO₃²⁻)+c(HCO₃⁻)+c(H₂CO₃)]",
                        "得失电子守恒例：Cu 与浓硝酸反应，Cu 失电子=生成 NO₂ 得电子"
                    )
                ),
                TopicSection(
                    "十字交叉与平均值",
                    "两组分混合的平均量介于两者之间，交叉差之比=两组分量之比。适用于平均摩尔质量、平均相对分子质量、混合气体密度、溶液混合浓度、反应热加权。",
                    listOf(
                        "平均摩尔质量 M=m总/n总；混合气体对 H₂ 相对密度 d=M/2",
                        "同温同压气体密度比=摩尔质量比；阿伏加德罗定律 PV=nRT 统摄气体计算",
                        "极值法：混合物按单一组分算上下限，实际值必在区间内"
                    )
                ),
                TopicSection(
                    "差量法与关系式法",
                    "反应前后质量/体积/物质的量之差与所求量成比例，列差量比例式。多步反应找关系式：如 FeS₂→2H₂SO₄、NH₃→HNO₃，按元素守恒一步到位，工业计算注意原料利用率与循环。",
                    listOf(
                        "图像计算：滴定曲线读突跃与半等当点（pH=pKa），沉淀曲线读 Ksp",
                        "pH 计算：强酸强碱混合先算过量 H⁺/OH⁻ 再取负对数；稀释 10 倍 pH 变化小于 1（弱酸碱）",
                        "溶度积：Qc>Ksp 析出沉淀，沉淀转化向 Ksp 更小方向"
                    ),
                    listOf(CompoundReaction("4FeS₂+11O₂=2Fe₂O₃+8SO₂", "高温", "关系式 FeS₂~2H₂SO₄ 的第一步"))
                )
            )
        )
    )
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun TopicHubScreen(navigate: (Route) -> Unit) {
    val dataOnly = ChemData.topics.filter { dt -> BuiltinTopics.all.none { it.id == dt.id } }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                .background(Palette.HeroGradient).padding(18.dp)) {
                Column {
                    Text("专题精讲", color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
                    Spacer(Modifier.height(4.dp))
                    Text("价电子 · 晶体金刚石 · 平衡 · 有机 · 复杂计算——每专题含要点、方程式与互动工具",
                        color = Color.White.copy(alpha = 0.92f), fontSize = 13.sp, lineHeight = 19.sp)
                }
            }
        }
        BuiltinTopics.all.forEach { topic ->
            item {
                val dataTopic = ChemData.topics.firstOrNull { it.id == topic.id }
                PressableCard(onClick = { navigate(Route.TopicDetail(topic.id)) },
                    corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(topic.title, color = Palette.TextMain, fontSize = 18.sp,
                                fontWeight = FontWeight.ExtraBold, maxLines = 1,
                                overflow = TextOverflow.Ellipsis)
                            Spacer(Modifier.height(4.dp))
                            Text(dataTopic?.subtitle?.ifBlank { topic.subtitle } ?: topic.subtitle,
                                color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp, maxLines = 2)
                            Spacer(Modifier.height(8.dp))
                            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
                                verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                TagChip("${topic.sections.size} 节要点")
                                TagChip("互动工具", Palette.Amber)
                                if (dataTopic != null) TagChip("含数据专题", Color(0xFF60A5FA))
                            }
                        }
                        FavStar(topic.id in Favorites.topics, onToggle = { Favorites.toggleTopic(topic.id) })
                        Text("›", color = Palette.Faint, fontSize = 24.sp)
                    }
                }
            }
        }
        dataOnly.forEach { topic ->
            item {
                PressableCard(onClick = { navigate(Route.TopicDetail(topic.id)) },
                    corner = 22, contentPadding = PaddingValues(18.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(topic.title, color = Palette.TextMain, fontSize = 18.sp,
                                fontWeight = FontWeight.ExtraBold, maxLines = 1,
                                overflow = TextOverflow.Ellipsis)
                            if (topic.subtitle.isNotBlank()) {
                                Spacer(Modifier.height(4.dp))
                                Text(topic.subtitle, color = Palette.Muted, fontSize = 13.sp,
                                    lineHeight = 19.sp, maxLines = 2)
                            }
                        }
                        FavStar(topic.id in Favorites.topics, onToggle = { Favorites.toggleTopic(topic.id) })
                        Text("›", color = Palette.Faint, fontSize = 24.sp)
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun TopicDetailScreen(id: String, navigate: (Route) -> Unit) {
    val builtin = BuiltinTopics.all.firstOrNull { it.id == id }
    val dataTopic = ChemData.topics.firstOrNull { it.id == id }
    if (builtin == null && dataTopic == null) {
        EmptyState("未找到该专题")
        return
    }
    val title = builtin?.title ?: dataTopic!!.title
    val subtitle = dataTopic?.subtitle?.ifBlank { builtin?.subtitle ?: "" } ?: builtin?.subtitle ?: ""
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp))
                .background(Palette.HeroGradient).padding(18.dp)) {
                Row(verticalAlignment = Alignment.Top) {
                    Column(Modifier.weight(1f)) {
                        Text(title, color = Color.White, fontSize = 21.sp,
                            fontWeight = FontWeight.ExtraBold, maxLines = 2, lineHeight = 28.sp)
                        if (subtitle.isNotBlank()) {
                            Spacer(Modifier.height(4.dp))
                            Text(subtitle, color = Color.White.copy(alpha = 0.92f),
                                fontSize = 13.sp, lineHeight = 19.sp)
                        }
                    }
                    FavStar(id in Favorites.topics, onToggle = { Favorites.toggleTopic(id) })
                }
            }
        }
        // 数据专题 sections 通用渲染（有则在前）
        dataTopic?.sections?.forEach { section ->
            item { TopicSectionCard(section, navigate) }
        }
        // 内置精选 sections
        builtin?.sections?.forEach { section ->
            item { TopicSectionCard(section, navigate) }
        }
        // 互动工具
        item {
            when (id) {
                "valence" -> ValenceTool(navigate)
                "crystal" -> CrystalTool(navigate)
                "equilibrium" -> EquilibriumTool(navigate)
                "organic" -> OrganicTool(navigate)
                "calculation" -> CalculationTool(navigate)
                else -> {
                    if (dataTopic == null || dataTopic.sections.isEmpty()) {
                        PressableCard(onClick = {}, corner = 20, contentPadding = PaddingValues(16.dp)) {
                            Text("本专题内容补充中，可先到知识点页按册章复习。",
                                color = Palette.Muted, fontSize = 14.sp, lineHeight = 21.sp)
                        }
                    }
                }
            }
        }
        item { Spacer(Modifier.height(32.dp)) }
    }
}

@Composable
private fun TopicSectionCard(section: TopicSection, navigate: ((Route) -> Unit)? = null) {
    PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
        Column {
            if (section.heading.isNotBlank()) {
                Text(section.heading, color = Palette.Mint, fontSize = 16.sp,
                    fontWeight = FontWeight.ExtraBold, lineHeight = 22.sp)
                Spacer(Modifier.height(6.dp))
            }
            if (section.body.isNotBlank()) {
                ChemText(subFormula(section.body), color = Palette.TextMain,
                    fontSize = 15.sp, lineHeight = 23.sp)
            }
            if (section.bullets.isNotEmpty()) {
                BulletBlock("", section.bullets.map { subFormula(it) })
            }
            section.equations.forEach { r ->
                Spacer(Modifier.height(6.dp))
                EquationText(r.equation, r.condition, Modifier.fillMaxWidth(), fontSize = 16f)
                Spacer(Modifier.height(3.dp))
                IonicEquationBlock(r.equation, r.condition, r.ionicEquation, compact = true,
                    applicable = r.ionicApplicable, note = r.ionicNote)
                if (navigate != null) {
                    Spacer(Modifier.height(6.dp))
                    Reaction3DChip(r.equation, r.condition, navigate = navigate)
                }
                if (r.note.isNotBlank()) {
                    Text(subFormula(r.note), color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
                }
            }
        }
    }
}

@Composable
private fun ToolCard(title: String, content: @Composable () -> Unit) {
    PressableCard(onClick = {}, corner = 22, contentPadding = PaddingValues(18.dp)) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(title, color = Palette.Amber, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold,
                maxLines = 1, overflow = TextOverflow.Ellipsis)
            content()
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun LinkChips(links: List<Pair<String, Route>>, navigate: (Route) -> Unit) {
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)) {
        links.forEach { (label, route) ->
            ToggleChip(label, false) { navigate(route) }
        }
    }
}

// ---------- 价电子互动：轨道表示式 ----------

// 常用元素电子排布兜底（数据 elements.electronConfig 缺失/为简写时用全写画轨道）
private val FULL_CONFIGS = mapOf(
    "H" to "1s1", "He" to "1s2", "Li" to "1s2 2s1", "Be" to "1s2 2s2",
    "B" to "1s2 2s2 2p1", "C" to "1s2 2s2 2p2", "N" to "1s2 2s2 2p3",
    "O" to "1s2 2s2 2p4", "F" to "1s2 2s2 2p5", "Ne" to "1s2 2s2 2p6",
    "Na" to "1s2 2s2 2p6 3s1", "Mg" to "1s2 2s2 2p6 3s2",
    "Al" to "1s2 2s2 2p6 3s2 3p1", "Si" to "1s2 2s2 2p6 3s2 3p2",
    "P" to "1s2 2s2 2p6 3s2 3p3", "S" to "1s2 2s2 2p6 3s2 3p4",
    "Cl" to "1s2 2s2 2p6 3s2 3p5", "Ar" to "1s2 2s2 2p6 3s2 3p6",
    "K" to "1s2 2s2 2p6 3s2 3p6 4s1", "Ca" to "1s2 2s2 2p6 3s2 3p6 4s2",
    "Fe" to "1s2 2s2 2p6 3s2 3p6 3d6 4s2", "Cu" to "1s2 2s2 2p6 3s2 3p6 3d10 4s1",
    "Zn" to "1s2 2s2 2p6 3s2 3p6 3d10 4s2", "Br" to "1s2 2s2 2p6 3s2 3p6 3d10 4s2 4p5"
)

private fun superscriptConfig(config: String): String {
    val sup = "⁰¹²³⁴⁵⁶⁷⁸⁹"
    return config.replace(Regex("([spdf])([0-9]+)")) { m ->
        m.groupValues[1] + m.groupValues[2].map { sup[it - '0'] }.joinToString("")
    }
}

@Composable
private fun ValenceTool(navigate: (Route) -> Unit) {
    val symbols = FULL_CONFIGS.keys.toList()
    var selected by remember { mutableStateOf("Fe") }
    val element = ChemData.elements.firstOrNull { it.symbol == selected }
    val config = FULL_CONFIGS[selected] ?: ""
    val subshells = config.split(" ").mapNotNull { token ->
        val m = Regex("([0-9])([spdf])([0-9]+)").matchEntire(token) ?: return@mapNotNull null
        Triple(m.groupValues[1] + m.groupValues[2], m.groupValues[2], m.groupValues[3].toInt())
    }
    val unpaired = subshells.sumOf { (_, type, count) ->
        val boxes = when (type) { "s" -> 1; "p" -> 3; "d" -> 5; else -> 7 }
        if (count <= boxes) count else 2 * boxes - count
    }
    val maxShell = subshells.maxOfOrNull { it.first[0].digitToInt() } ?: 1
    val outerElectrons = subshells.filter { it.first[0].digitToInt() == maxShell }.sumOf { it.third }
    val valence = element?.valenceElectrons?.takeIf { it > 0 } ?: run {
        // 过渡金属价电子含 (n-1)d
        val dElectrons = subshells.filter {
            it.first[0].digitToInt() == maxShell - 1 && it.second == "d"
        }.sumOf { it.third }
        if (dElectrons in 1..9 || (selected in listOf("Cu", "Zn"))) outerElectrons + dElectrons
        else outerElectrons
    }
    ToolCard("互动：轨道表示式与价电子") {
        Row(Modifier.horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            symbols.forEach { sym ->
                val sel = sym == selected
                Box(Modifier.clip(CircleShape)
                    .background(if (sel) Palette.Teal else Palette.Surface2)
                    .clickable { selected = sym }
                    .padding(horizontal = 14.dp, vertical = 11.dp)) {
                    Text(sym, color = if (sel) Color(0xFF04211D) else Palette.TextMain,
                        fontSize = 14.sp, fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                }
            }
        }
        Text(
            "${element?.name ?: ""} $selected" +
                (element?.let { " · 第 ${it.period} 周期" + if (it.group > 0) " 第 ${it.group} 族" else "" } ?: "") +
                " · 电子排布 ${superscriptConfig(config)}",
            color = Palette.TextMain, fontSize = 14.sp, lineHeight = 20.sp
        )
        // 轨道盒子：洪特规则先分占（↑）再配对（↓）
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            subshells.chunked(3).forEach { rowShells ->
                Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    rowShells.forEach { (label, type, count) ->
                        val boxes = when (type) { "s" -> 1; "p" -> 3; "d" -> 5; else -> 7 }
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                                for (b in 0 until boxes) {
                                    val up = count > b
                                    val down = count > boxes + b
                                    Box(
                                        Modifier.size(width = 24.dp, height = 30.dp)
                                            .border(1.2.dp, Palette.Stroke, RoundedCornerShape(5.dp))
                                            .background(Palette.Surface2, RoundedCornerShape(5.dp)),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Text(
                                            when { up && down -> "↑↓"; up -> "↑"; else -> "" },
                                            color = Palette.Teal, fontSize = 12.sp,
                                            fontWeight = FontWeight.ExtraBold, maxLines = 1, softWrap = false
                                        )
                                    }
                                }
                            }
                            Spacer(Modifier.height(3.dp))
                            Text(label, color = Palette.Muted, fontSize = 12.sp,
                                fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                        }
                    }
                }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            ReadoutChip("价电子数", "$valence", Modifier.weight(1f))
            ReadoutChip("最外层电子", "$outerElectrons", Modifier.weight(1f))
            ReadoutChip("未成对电子", "$unpaired", Modifier.weight(1f))
        }
        if (!element?.oxidationStates.isNullOrBlank()) {
            Text("常见化合价：${element!!.oxidationStates}", color = Palette.Muted, fontSize = 13.sp)
        }
        if (element != null && element.electronegativity > 0) {
            Text("电负性：${trimNum(element.electronegativity)}", color = Palette.Muted, fontSize = 13.sp)
        }
        LinkChips(listOf(
            "元素周期表" to Route.Periodic,
            "分子晶体 3D" to Route.MoleculeLab,
            "知识点" to Route.Knowledge
        ), navigate)
    }
}

// ---------- 晶体互动：均摊法 ----------

@Composable
private fun CrystalTool(navigate: (Route) -> Unit) {
    val positions = listOf("顶角 (⅛)" to 0.125f, "棱上 (¼)" to 0.25f,
        "面心 (½)" to 0.5f, "体心 (1)" to 1f)
    var posIndex by remember { mutableIntStateOf(0) }
    var count by remember { mutableFloatStateOf(8f) }
    val atoms = positions[posIndex].second * count
    ToolCard("互动：晶胞均摊法计算") {
        SegmentedRow(positions.map { it.first }, posIndex) { posIndex = it }
        ParamSliderRow("该位置原子个数", count, 1f..24f, "${count.toInt()} 个") { count = it }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            ReadoutChip("均摊贡献", positions[posIndex].first.substringAfter(" "), Modifier.weight(1f))
            ReadoutChip("晶胞内原子数", trimNum(atoms.toDouble()), Modifier.weight(1f))
        }
        ChemText("例：NaCl 晶胞 Cl⁻ 在顶角 8 个+面心 6 个 → 8×\\frac{1}{8}+6×\\frac{1}{2}=4；Na⁺ 在棱上 12 个+体心 1 个 → 12×\\frac{1}{4}+1=4。",
            color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
        LinkChips(listOf(
            "金刚石 3D" to Route.MoleculeDetail("diamond"),
            "石墨 3D" to Route.MoleculeDetail("graphite"),
            "NaCl 晶体 3D" to Route.MoleculeDetail("nacl"),
            "SiO₂ 3D" to Route.MoleculeDetail("sio2"),
            "铜晶体 3D" to Route.MoleculeDetail("cu")
        ), navigate)
    }
}

// ---------- 平衡互动：Q 与 K ----------

@Composable
private fun EquilibriumTool(navigate: (Route) -> Unit) {
    var ca by remember { mutableFloatStateOf(0.60f) }
    var cb by remember { mutableFloatStateOf(0.60f) }
    var cc by remember { mutableFloatStateOf(0.20f) }
    var cd by remember { mutableFloatStateOf(0.20f) }
    var logK by remember { mutableFloatStateOf(0f) }
    val k = 10f.pow(logK)
    val q = (cc * cd) / max(ca * cb, 1e-6f)
    val direction = when {
        abs(log10(max(q, 1e-9f)) - logK) < 0.02f -> "已达平衡"
        q < k -> "正向移动"
        else -> "逆向移动"
    }
    ToolCard("互动：浓度商 Q 与平衡常数 K（A+B⇌C+D）") {
        ParamSliderRow("c(A)", ca, 0.01f..2f, String.format("%.2f mol·L⁻¹", ca)) { ca = it }
        ParamSliderRow("c(B)", cb, 0.01f..2f, String.format("%.2f mol·L⁻¹", cb)) { cb = it }
        ParamSliderRow("c(C)", cc, 0.01f..2f, String.format("%.2f mol·L⁻¹", cc)) { cc = it }
        ParamSliderRow("c(D)", cd, 0.01f..2f, String.format("%.2f mol·L⁻¹", cd)) { cd = it }
        ParamSliderRow("lg K（温度决定）", logK, -3f..3f, "K=${String.format("%.3g", k)}") { logK = it }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            ReadoutChip("浓度商 Q", String.format("%.3g", q), Modifier.weight(1f))
            ReadoutChip("平衡常数 K", String.format("%.3g", k), Modifier.weight(1f))
            ReadoutChip("移动方向", direction, Modifier.weight(1f))
        }
        Text("Q<K 正向、Q=K 平衡、Q>K 逆向；改变浓度只改变 Q，改变温度才改变 K。",
            color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
        LinkChips(listOf(
            "平衡移动模拟" to Route.VirtualSim("equilibrium"),
            "反应方程式" to Route.Reactions,
            "计算公式" to Route.Formulas
        ), navigate)
    }
}

// ---------- 有机互动：同分异构 + 官能团 ----------

@Composable
private fun OrganicTool(navigate: (Route) -> Unit) {
    var carbons by remember { mutableFloatStateOf(6f) }
    val isomerCounts = listOf(1, 1, 1, 2, 3, 5, 9, 18, 35, 75)
    val groups = listOf(
        Triple("碳碳双键", "CH₂=CH₂+Br₂=CH₂BrCH₂Br", "加成褪色、酸性 KMnO₄ 氧化、加聚"),
        Triple("羟基", "2CH₃CH₂OH+O₂=2CH₃CHO+2H₂O", "Cu 催化加热氧化；与 Na 放 H₂；酯化；消去"),
        Triple("醛基", "CH₃CHO+2Ag(NH₃)₂OH=CH₃COONH₄+2Ag↓+3NH₃+H₂O", "水浴加热银镜；与新制 Cu(OH)₂ 砖红沉淀"),
        Triple("羧基", "2CH₃COOH+Na₂CO₃=2CH₃COONa+H₂O+CO₂↑", "酸性强于碳酸；酯化"),
        Triple("酯基", "CH₃COOCH₂CH₃+NaOH=CH₃COONa+CH₃CH₂OH", "碱性水解（皂化）完全"),
        Triple("酚羟基", "C₆H₅OH+3Br₂=C₆H₂Br₃OH↓+3HBr", "弱酸性；浓溴水白色沉淀；FeCl₃ 显紫色")
    )
    var groupIndex by remember { mutableIntStateOf(0) }
    val group = groups[groupIndex]
    val condition = when (groupIndex) {
        1 -> "Cu催化加热"; 2 -> "水浴加热"; else -> ""
    }
    ToolCard("互动：烷烃同分异构数 · 官能团特征反应") {
        ParamSliderRow("烷烃碳原子数 n", carbons, 1f..10f, "C${carbons.toInt()}H${2 * carbons.toInt() + 2}") {
            carbons = it
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            ReadoutChip("同分异构体", "${isomerCounts[carbons.toInt() - 1]} 种", Modifier.weight(1f))
            ReadoutChip("一氯代物上限", "≤ 氢的种类数", Modifier.weight(1f))
        }
        Row(Modifier.horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            groups.forEachIndexed { i, g ->
                val sel = i == groupIndex
                Box(Modifier.clip(CircleShape)
                    .background(if (sel) Palette.Teal else Palette.Surface2)
                    .clickable { groupIndex = i }
                    .padding(horizontal = 14.dp, vertical = 11.dp)) {
                    Text(g.first, color = if (sel) Color(0xFF04211D) else Palette.TextMain,
                        fontSize = 14.sp, fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false)
                }
            }
        }
        EquationText(group.second, condition, Modifier.fillMaxWidth(), fontSize = 15f)
        IonicEquationBlock(group.second, condition, compact = true)
        Reaction3DChip(group.second, condition, navigate = navigate)
        Text(group.third, color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp)
        LinkChips(listOf(
            "苯 3D" to Route.MoleculeDetail("benzene"),
            "乙醇 3D" to Route.MoleculeDetail("ethanol"),
            "乙酸 3D" to Route.MoleculeDetail("acetic"),
            "乙烯 3D" to Route.MoleculeDetail("c2h4"),
            "化合物查询" to Route.Compounds
        ), navigate)
    }
}

// ---------- 计算互动：十字交叉 + pH 混合 ----------

@Composable
private fun CalculationTool(navigate: (Route) -> Unit) {
    var valueA by remember { mutableFloatStateOf(28f) }
    var valueB by remember { mutableFloatStateOf(44f) }
    var average by remember { mutableFloatStateOf(34f) }
    val lo = minOf(valueA, valueB); val hi = maxOf(valueA, valueB)
    val avgClamped = average.coerceIn(lo + 0.1f, hi - 0.1f)
    // 十字交叉：nA/nB = (hi-avg)/(avg-lo)（A 为较小者时）；按 A/B 原位计算
    val ratioA = abs(valueB - avgClamped)
    val ratioB = abs(avgClamped - valueA)
    var acidConc by remember { mutableFloatStateOf(0.10f) }
    var acidVol by remember { mutableFloatStateOf(20f) }
    var baseConc by remember { mutableFloatStateOf(0.10f) }
    var baseVol by remember { mutableFloatStateOf(10f) }
    val excessH = (acidConc * acidVol - baseConc * baseVol) / (acidVol + baseVol) // mol·L⁻¹ 量级
    val ph = when {
        abs(excessH) < 1e-7f -> 7f
        excessH > 0 -> -log10(excessH)
        else -> 14f + log10(-excessH)
    }
    ToolCard("互动：十字交叉法 · 强酸强碱混合 pH") {
        Text("十字交叉（例：N₂ 与 CO₂ 混合平均摩尔质量）", color = Palette.TextMain,
            fontSize = 14.sp, fontWeight = FontWeight.Bold)
        ParamSliderRow("组分 A 的量（如 M=28）", valueA, 2f..100f, String.format("%.0f", valueA)) { valueA = it }
        ParamSliderRow("组分 B 的量（如 M=44）", valueB, 2f..100f, String.format("%.0f", valueB)) { valueB = it }
        ParamSliderRow("混合平均值", average, 2f..100f, String.format("%.1f", avgClamped)) { average = it }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            ReadoutChip("n(A) : n(B)", String.format("%.2f : %.2f", ratioA, ratioB), Modifier.weight(1f))
            ReadoutChip("A 的物质的量分数",
                String.format("%.1f%%", ratioA / max(ratioA + ratioB, 1e-6f) * 100), Modifier.weight(1f))
        }
        Spacer(Modifier.height(4.dp))
        Text("强酸 + 强碱混合后 pH（先算过量）", color = Palette.TextMain,
            fontSize = 14.sp, fontWeight = FontWeight.Bold)
        ParamSliderRow("盐酸浓度", acidConc, 0.01f..1f, String.format("%.2f mol·L⁻¹", acidConc)) { acidConc = it }
        ParamSliderRow("盐酸体积", acidVol, 1f..50f, String.format("%.0f mL", acidVol)) { acidVol = it }
        ParamSliderRow("NaOH 浓度", baseConc, 0.01f..1f, String.format("%.2f mol·L⁻¹", baseConc)) { baseConc = it }
        ParamSliderRow("NaOH 体积", baseVol, 1f..50f, String.format("%.0f mL", baseVol)) { baseVol = it }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            ReadoutChip("混合后 pH", String.format("%.2f", ph.coerceIn(0f, 14f)), Modifier.weight(1f))
            ReadoutChip("过量", when {
                abs(excessH) < 1e-7f -> "恰好中和"
                excessH > 0 -> "盐酸过量"
                else -> "NaOH 过量"
            }, Modifier.weight(1f))
        }
        LinkChips(listOf(
            "计算工具箱" to Route.Calculator,
            "计算公式" to Route.Formulas,
            "滴定模拟" to Route.VirtualSim("titration")
        ), navigate)
    }
}
