package com.tifen.chem

/**
 * 实验方程式精选兜底：数据表 experiments 若带 equations/ionicEquations 可选字段则优先用数据；
 * 缺失时按实验名关键词匹配下表（完整方程式 + 离子方程式 + 现象对应）。
 * 纯物理分离类实验（蒸馏/萃取/层析等）明确标注无化学反应，不硬凑方程式。
 */
data class ExperimentEquationInfo(
    val equations: List<CompoundReaction>,
    val ionicEquations: List<String> = emptyList(),
    val phenomenonNote: String = ""
)

private fun eq(equation: String, condition: String = "", note: String = "") =
    CompoundReaction(equation, condition, note)

private val RULES: List<Pair<List<String>, ExperimentEquationInfo>> = listOf(
    listOf("粗盐提纯", "过滤与蒸发") to ExperimentEquationInfo(
        listOf(
            eq("BaCl₂+Na₂SO₄=BaSO₄↓+2NaCl", "", "除 SO₄²⁻，生成白色沉淀"),
            eq("MgCl₂+2NaOH=Mg(OH)₂↓+2NaCl", "", "除 Mg²⁺，生成白色沉淀"),
            eq("CaCl₂+Na₂CO₃=CaCO₃↓+2NaCl", "", "除 Ca²⁺ 与过量 Ba²⁺"),
            eq("Na₂CO₃+2HCl=2NaCl+H₂O+CO₂↑", "", "加盐酸除过量 CO₃²⁻，冒气泡")
        ),
        listOf("Ba²⁺+SO₄²⁻=BaSO₄↓", "Mg²⁺+2OH⁻=Mg(OH)₂↓", "Ca²⁺+CO₃²⁻=CaCO₃↓"),
        "现象对应：每加一种除杂试剂出现白色沉淀即对应一种杂质离子被除去；碳酸钠必须在氯化钡之后加入。"
    ),
    listOf("配制一定物质的量浓度") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "本实验为定量配制，无化学反应；关键是 c=n/V 与容量瓶定容读数（视线与凹液面最低处相平）。"
    ),
    listOf("钠与水") to ExperimentEquationInfo(
        listOf(eq("2Na+2H₂O=2NaOH+H₂↑", "", "浮、熔、游、响、红")),
        listOf("2Na+2H₂O=2Na⁺+2OH⁻+H₂↑"),
        "现象对应：钠浮于水面（密度小）、熔成小球（放热）、四处游动（产 H₂）、酚酞变红（生成 NaOH）。"
    ),
    listOf("钠在空气中加热") to ExperimentEquationInfo(
        listOf(
            eq("4Na+O₂=2Na₂O", "常温", "切面变暗，生成白色 Na₂O"),
            eq("2Na+O₂=Na₂O₂", "点燃", "黄色火焰，生成淡黄色 Na₂O₂")
        ), emptyList(),
        "现象对应：常温缓慢氧化只变暗；加热点燃剧烈燃烧，产物颜色由白转淡黄。"
    ),
    listOf("焰色") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "焰色是物理现象（电子跃迁发光），无化学方程式；钠黄、钾紫（透过钴玻璃）、钙砖红、铜绿、钡黄绿、锶洋红。"
    ),
    listOf("氯气的实验室制取") to ExperimentEquationInfo(
        listOf(eq("MnO₂+4HCl(浓)=MnCl₂+Cl₂↑+2H₂O", "加热", "黄绿色气体，向上排空气法收集")),
        listOf("MnO₂+4H⁺+2Cl⁻=Mn²⁺+Cl₂↑+2H₂O"),
        "现象对应：烧瓶中产生黄绿色气体即 Cl₂；尾气用 NaOH 溶液吸收（Cl₂+2NaOH=NaCl+NaClO+H₂O）。"
    ),
    listOf("氯水", "次氯酸") to ExperimentEquationInfo(
        listOf(
            eq("Cl₂+H₂O=HCl+HClO", "", "氯水呈浅黄绿色，具漂白性"),
            eq("2HClO=2HCl+O₂↑", "光照", "久置氯水酸性增强、漂白性减弱")
        ),
        listOf("Cl₂+H₂O=H⁺+Cl⁻+HClO"),
        "现象对应：有色布条褪色是 HClO 漂白；光照后冒气泡、pH 减小对应 HClO 分解。"
    ),
    listOf("铁与水蒸气") to ExperimentEquationInfo(
        listOf(eq("3Fe+4H₂O(g)=Fe₃O₄+4H₂", "高温", "生成黑色 Fe₃O₄，点燃肥皂泡有爆鸣")),
        emptyList(),
        "现象对应：铁粉红热、生成黑色固体；收集的气体点燃有爆鸣声证明是 H₂。"
    ),
    listOf("氢氧化亚铁") to ExperimentEquationInfo(
        listOf(
            eq("FeSO₄+2NaOH=Fe(OH)₂↓+Na₂SO₄", "", "白色沉淀"),
            eq("4Fe(OH)₂+O₂+2H₂O=4Fe(OH)₃", "", "迅速变灰绿，最终红褐")
        ),
        listOf("Fe²⁺+2OH⁻=Fe(OH)₂↓"),
        "现象对应：白色→灰绿色→红褐色的颜色变化即 Fe(OH)₂ 被氧化全过程，须隔绝空气操作。"
    ),
    listOf("三价铁", "铁离子与亚铁") to ExperimentEquationInfo(
        listOf(
            eq("FeCl₃+3KSCN=Fe(SCN)₃+3KCl", "", "溶液变血红色，检验 Fe³⁺"),
            eq("2FeCl₂+Cl₂=2FeCl₃", "", "浅绿色变棕黄色"),
            eq("2FeCl₃+Fe=3FeCl₂", "", "棕黄色变浅绿色")
        ),
        listOf("Fe³⁺+3SCN⁻=Fe(SCN)₃", "2Fe²⁺+Cl₂=2Fe³⁺+2Cl⁻", "2Fe³⁺+Fe=3Fe²⁺"),
        "现象对应：加 KSCN 变血红证明有 Fe³⁺；加氯水后变红证明原有 Fe²⁺。"
    ),
    listOf("铝与氢氧化钠") to ExperimentEquationInfo(
        listOf(eq("2Al+2NaOH+2H₂O=2NaAlO₂+3H₂↑", "", "铝片溶解，产生气泡")),
        listOf("2Al+2OH⁻+2H₂O=2AlO₂⁻+3H₂↑"),
        "现象对应：铝既能与酸又能与强碱反应放 H₂，是铝两性的核心证据（氧化剂是水）。"
    ),
    listOf("氧化铝与氢氧化铝", "两性") to ExperimentEquationInfo(
        listOf(
            eq("Al(OH)₃+3HCl=AlCl₃+3H₂O", "", "沉淀溶于酸"),
            eq("Al(OH)₃+NaOH=NaAlO₂+2H₂O", "", "沉淀溶于强碱"),
            eq("AlCl₃+3NH₃·H₂O=Al(OH)₃↓+3NH₄Cl", "", "实验室制 Al(OH)₃ 用氨水")
        ),
        listOf("Al(OH)₃+3H⁺=Al³⁺+3H₂O", "Al(OH)₃+OH⁻=AlO₂⁻+2H₂O"),
        "现象对应：白色沉淀既溶于盐酸又溶于 NaOH 溶液，即两性氢氧化物。"
    ),
    listOf("铝热") to ExperimentEquationInfo(
        listOf(eq("2Al+Fe₂O₃=Al₂O₃+2Fe", "高温", "火星四射，生成熔融铁")),
        emptyList(),
        "现象对应：镁条引燃后剧烈反应、放出大量热，熔融铁落入沙中冷却成铁珠。"
    ),
    listOf("碳酸钠与碳酸氢钠") to ExperimentEquationInfo(
        listOf(
            eq("2NaHCO₃=Na₂CO₃+H₂O+CO₂↑", "加热", "NaHCO₃ 受热分解，石灰水变浑浊"),
            eq("Na₂CO₃+2HCl=2NaCl+H₂O+CO₂↑", "", "与酸反应较慢"),
            eq("NaHCO₃+HCl=NaCl+H₂O+CO₂↑", "", "与酸反应更剧烈")
        ),
        listOf("CO₃²⁻+2H⁺=H₂O+CO₂↑", "HCO₃⁻+H⁺=H₂O+CO₂↑"),
        "现象对应：加热时只有 NaHCO₃ 一侧石灰水变浑浊；等量酸下 NaHCO₃ 产气更快。"
    ),
    listOf("萃取", "分液") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "萃取是物理分离（溶质在两种互不相溶溶剂中溶解度不同），无化学反应；碘水加 CCl₄ 振荡后下层紫红、上层近无色。"
    ),
    listOf("蒸馏", "分馏", "海水淡化") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "蒸馏/分馏是物理分离（沸点不同），无化学反应；温度计水银球位于蒸馏烧瓶支管口处，冷凝水下进上出。"
    ),
    listOf("结晶水含量") to ExperimentEquationInfo(
        listOf(eq("CuSO₄·5H₂O=CuSO₄+5H₂O", "加热", "蓝色晶体变白粉末")),
        emptyList(),
        "现象对应：蓝色→白色对应失去结晶水；恒重操作保证完全脱水，由失重算结晶水数目。"
    ),
    listOf("中和热") to ExperimentEquationInfo(
        listOf(eq("HCl+NaOH=NaCl+H₂O", "", "ΔH≈−57.3 kJ·mol⁻¹（强酸强碱稀溶液）")),
        listOf("H⁺+OH⁻=H₂O"),
        "现象对应：混合后温度升高即中和放热；环形玻璃搅拌棒、保温杯减少热损失。"
    ),
    listOf("酸碱中和滴定", "滴定曲线") to ExperimentEquationInfo(
        listOf(eq("HCl+NaOH=NaCl+H₂O", "", "酚酞由无色变浅粉红为终点")),
        listOf("H⁺+OH⁻=H₂O"),
        "现象对应：锥形瓶溶液变浅粉红且半分钟不褪色即终点；曲线突跃段对应终点附近 pH 骤变。"
    ),
    listOf("反应速率", "速率因素") to ExperimentEquationInfo(
        listOf(eq("Zn+H₂SO₄=ZnSO₄+H₂↑", "", "测 H₂ 体积随时间变化求速率")),
        listOf("Zn+2H⁺=Zn²⁺+H₂↑"),
        "现象对应：气泡产生快慢即速率大小；曲线斜率=瞬时速率，温度/浓度/催化剂改变斜率不改变产气总量。"
    ),
    listOf("重铬酸钾", "化学平衡移动") to ExperimentEquationInfo(
        listOf(eq("Cr₂O₇²⁻+H₂O⇌2CrO₄²⁻+2H⁺", "", "橙色 ⇌ 黄色")),
        listOf("Cr₂O₇²⁻+H₂O⇌2CrO₄²⁻+2H⁺"),
        "现象对应：加酸变橙（逆向）、加碱变黄（正向），颜色即平衡移动方向的指示。"
    ),
    listOf("二氧化氮平衡") to ExperimentEquationInfo(
        listOf(eq("2NO₂⇌N₂O₄", "", "红棕色 ⇌ 无色，ΔH<0")),
        emptyList(),
        "现象对应：热水浴颜色变深（升温逆向）、冰水浴颜色变浅（降温正向）。"
    ),
    listOf("氯化铁与硫氰化钾平衡") to ExperimentEquationInfo(
        listOf(eq("Fe³⁺+3SCN⁻⇌Fe(SCN)₃", "", "血红色")),
        listOf("Fe³⁺+3SCN⁻⇌Fe(SCN)₃"),
        "现象对应：加 FeCl₃ 或 KSCN 颜色加深（正向），加 NaOH 生成沉淀颜色变浅（逆向）。"
    ),
    listOf("原电池", "燃料电池", "铅酸蓄电池") to ExperimentEquationInfo(
        listOf(eq("Zn+CuSO₄=ZnSO₄+Cu", "", "锌铜原电池总反应")),
        listOf("负极 Zn−2e⁻=Zn²⁺", "正极 Cu²⁺+2e⁻=Cu"),
        "现象对应：锌片溶解、铜片增重、电流表指针偏转；盐桥中阳离子移向正极区、阴离子移向负极区。"
    ),
    listOf("电解氯化铜") to ExperimentEquationInfo(
        listOf(eq("CuCl₂=Cu+Cl₂↑", "通电", "阴极析出红色铜，阳极黄绿色气体")),
        listOf("阴极 Cu²⁺+2e⁻=Cu", "阳极 2Cl⁻−2e⁻=Cl₂↑"),
        "现象对应：阴极红色固体、阳极刺激性黄绿色气体使湿润淀粉碘化钾试纸变蓝。"
    ),
    listOf("电解饱和食盐水") to ExperimentEquationInfo(
        listOf(eq("2NaCl+2H₂O=2NaOH+H₂↑+Cl₂↑", "通电", "氯碱工业原理")),
        listOf("阴极 2H⁺+2e⁻=H₂↑", "阳极 2Cl⁻−2e⁻=Cl₂↑"),
        "现象对应：阴极区酚酞变红（生成 NaOH）、阳极黄绿色 Cl₂、阴极 H₂。"
    ),
    listOf("电解水") to ExperimentEquationInfo(
        listOf(eq("2H₂O=2H₂↑+O₂↑", "通电", "H₂ 与 O₂ 体积比 2:1")),
        listOf("阴极 2H⁺+2e⁻=H₂↑", "阳极 4OH⁻−4e⁻=O₂↑+2H₂O"),
        "现象对应：负极气体体积约为正极 2 倍；负极 H₂ 点燃、正极 O₂ 使带火星木条复燃。"
    ),
    listOf("电镀", "粗铜精炼", "电解精炼") to ExperimentEquationInfo(
        listOf(eq("Cu²⁺+2e⁻=Cu", "", "阴极镀铜；阳极 Cu−2e⁻=Cu²⁺ 溶解补液")),
        listOf("阴极 Cu²⁺+2e⁻=Cu", "阳极 Cu−2e⁻=Cu²⁺"),
        "现象对应：镀件表面析出光亮铜层，阳极铜板逐渐溶解，溶液蓝色基本不变。"
    ),
    listOf("金属腐蚀", "牺牲阳极") to ExperimentEquationInfo(
        listOf(eq("2Fe+O₂+2H₂O=2Fe(OH)₂", "", "吸氧腐蚀总反应（负极 Fe−2e⁻=Fe²⁺）")),
        listOf("Fe²⁺+2OH⁻=Fe(OH)₂", "4Fe(OH)₂+O₂+2H₂O=4Fe(OH)₃"),
        "现象对应：铁钉在盐水中锈蚀最快；连接锌片的铁被保护（牺牲阳极）。"
    ),
    listOf("弱电解质电离", "醋酸") to ExperimentEquationInfo(
        listOf(eq("CH₃COOH⇌CH₃COO⁻+H⁺", "", "加水稀释电离程度增大")),
        listOf("CH₃COOH⇌CH₃COO⁻+H⁺"),
        "现象对应：pH 大于同浓度盐酸；加醋酸钠固体 pH 增大（同离子效应抑制电离）。"
    ),
    listOf("盐类水解", "水解因素") to ExperimentEquationInfo(
        listOf(
            eq("NH₄⁺+H₂O⇌NH₃·H₂O+H⁺", "", "铵盐溶液呈酸性"),
            eq("CH₃COO⁻+H₂O⇌CH₃COOH+OH⁻", "", "醋酸盐溶液呈碱性")
        ),
        listOf("NH₄⁺+H₂O⇌NH₃·H₂O+H⁺", "CH₃COO⁻+H₂O⇌CH₃COOH+OH⁻"),
        "现象对应：测得 pH 偏离 7 即水解证据；升温水解程度增大，pH 变化更明显。"
    ),
    listOf("沉淀溶解", "沉淀转化", "溶度积") to ExperimentEquationInfo(
        listOf(
            eq("AgCl+NaI=AgI+NaCl", "", "白色沉淀转黄色"),
            eq("2AgI+Na₂S=Ag₂S+2NaI", "", "黄色沉淀转黑色")
        ),
        listOf("AgCl(s)⇌Ag⁺+Cl⁻", "Ag⁺+I⁻=AgI↓", "2Ag⁺+S²⁻=Ag₂S↓"),
        "现象对应：沉淀颜色白→黄→黑，即向溶解度更小的方向转化。"
    ),
    listOf("氢氧化镁沉淀转化") to ExperimentEquationInfo(
        listOf(eq("Mg(OH)₂+2FeCl₃=2Fe(OH)₃+3MgCl₂", "", "白色沉淀转红褐色")),
        listOf("Mg(OH)₂(s)⇌Mg²⁺+2OH⁻", "Fe³⁺+3OH⁻=Fe(OH)₃↓"),
        "现象对应：白色 Mg(OH)₂ 逐渐变为红褐色 Fe(OH)₃，沉淀向更难溶方向转化。"
    ),
    listOf("乙醇催化氧化") to ExperimentEquationInfo(
        listOf(eq("2CH₃CH₂OH+O₂=2CH₃CHO+2H₂O", "Cu催化加热", "铜丝黑→红交替，有刺激性气味")),
        emptyList(),
        "现象对应：灼热铜丝插入乙醇变红（CuO 被还原），反复操作闻到乙醛刺激性气味。"
    ),
    listOf("乙酸乙酯") to ExperimentEquationInfo(
        listOf(eq("CH₃COOH+CH₃CH₂OH⇌CH₃COOCH₂CH₃+H₂O", "浓硫酸加热", "饱和 Na₂CO₃ 液面上有油状液体")),
        emptyList(),
        "现象对应：导管口上方油状分层、果香气味即乙酸乙酯；饱和碳酸钠吸收乙醇、乙酸并降低酯溶解度。"
    ),
    listOf("银镜") to ExperimentEquationInfo(
        listOf(eq("CH₃CHO+2Ag(NH₃)₂OH=CH₃COONH₄+2Ag↓+3NH₃+H₂O", "水浴加热", "试管内壁光亮银镜")),
        emptyList(),
        "现象对应：水浴加热后内壁附着光亮银层，证明醛基还原性；试管须洁净、碱性环境。"
    ),
    listOf("葡萄糖与新制氢氧化铜", "醛基检验") to ExperimentEquationInfo(
        listOf(eq("CH₂OH(CHOH)₄CHO+2Cu(OH)₂=CH₂OH(CHOH)₄COOH+Cu₂O↓+2H₂O", "加热", "蓝色悬浊液变砖红色沉淀")),
        emptyList(),
        "现象对应：加热后出现砖红色 Cu₂O 沉淀，证明葡萄糖含醛基（还原性糖）。"
    ),
    listOf("淀粉水解") to ExperimentEquationInfo(
        listOf(eq("(C₆H₁₀O₅)n+nH₂O=nC₆H₁₂O₆", "稀硫酸加热", "水解产物用银镜/新制 Cu(OH)₂ 检验")),
        emptyList(),
        "现象对应：先加 NaOH 中和酸再检验葡萄糖；碘液不变蓝说明淀粉已完全水解。"
    ),
    listOf("蛋白质") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "盐析是可逆的物理变化（加饱和 (NH₄)₂SO₄ 析出、加水再溶解）；变性不可逆（加热/重金属盐/强酸碱）；颜色反应：浓硝酸使蛋白质变黄（含苯环）。"
    ),
    listOf("皂化") to ExperimentEquationInfo(
        listOf(eq("(C₁₇H₃₅COO)₃C₃H₅+3NaOH=3C₁₇H₃₅COONa+C₃H₅(OH)₃", "加热", "硬脂酸甘油酯皂化，加入饱和食盐水析出肥皂")),
        emptyList(),
        "现象对应：混合液不再分层即皂化完全；盐析后上层固体为肥皂。"
    ),
    listOf("苯的溴代") to ExperimentEquationInfo(
        listOf(eq("C₆H₆+Br₂=C₆H₅Br+HBr", "FeBr₃", "导管口白雾，AgNO₃ 溶液淡黄沉淀")),
        emptyList(),
        "现象对应：反应放热、溴色褪去，逸出 HBr 使石蕊变红、与 AgNO₃ 生成淡黄色 AgBr。"
    ),
    listOf("苯的硝化") to ExperimentEquationInfo(
        listOf(eq("C₆H₆+HNO₃=C₆H₅NO₂+H₂O", "浓硫酸加热", "50~60 ℃水浴，生成苦杏仁味油状液体")),
        emptyList(),
        "现象对应：水浴控温防副反应；产物硝基苯为无色油状液体、密度大于水。"
    ),
    listOf("乙烯的实验室制取") to ExperimentEquationInfo(
        listOf(eq("CH₃CH₂OH=CH₂=CH₂↑+H₂O", "浓硫酸加热", "170 ℃消去，气体使溴水/酸性 KMnO₄ 褪色")),
        emptyList(),
        "现象对应：温度计控 170 ℃；乙烯使溴的四氯化碳溶液褪色（加成）、使酸性高锰酸钾褪色（氧化）。"
    ),
    listOf("乙炔的实验室制取") to ExperimentEquationInfo(
        listOf(eq("CaC₂+2H₂O=Ca(OH)₂+C₂H₂↑", "", "电石与饱和食盐水，剧烈产气")),
        emptyList(),
        "现象对应：用饱和食盐水减缓反应速率；乙炔使溴水褪色、燃烧火焰明亮伴浓烟。"
    ),
    listOf("溴乙烷") to ExperimentEquationInfo(
        listOf(
            eq("CH₃CH₂Br+NaOH=CH₃CH₂OH+NaBr", "水溶液加热", "水解（取代）"),
            eq("CH₃CH₂Br+NaOH=CH₂=CH₂↑+NaBr+H₂O", "醇溶液加热", "消去")
        ),
        emptyList(),
        "现象对应：水解后加硝酸酸化再加 AgNO₃ 得淡黄沉淀；消去产物使溴水褪色（先除乙醇蒸气）。"
    ),
    listOf("苯酚") to ExperimentEquationInfo(
        listOf(
            eq("C₆H₅OH+NaOH=C₆H₅ONa+H₂O", "", "浑浊变澄清"),
            eq("C₆H₅OH+3Br₂=C₆H₂Br₃OH↓+3HBr", "", "白色沉淀，检验苯酚")
        ),
        emptyList(),
        "现象对应：苯酚浊液加 NaOH 变澄清、通 CO₂ 又变浑浊（酸性弱于碳酸）；浓溴水白色沉淀灵敏检验。"
    ),
    listOf("羧酸酸性") to ExperimentEquationInfo(
        listOf(eq("2CH₃COOH+Na₂CO₃=2CH₃COONa+H₂O+CO₂↑", "", "乙酸酸性强于碳酸")),
        listOf("2CH₃COOH+CO₃²⁻=2CH₃COO⁻+H₂O+CO₂↑"),
        "现象对应：乙酸使碳酸钠溶液冒气泡，证明酸性：乙酸>碳酸>苯酚。"
    ),
    listOf("酯的水解") to ExperimentEquationInfo(
        listOf(eq("CH₃COOCH₂CH₃+H₂O⇌CH₃COOH+CH₃CH₂OH", "稀硫酸加热", "酸催化可逆；碱催化完全")),
        emptyList(),
        "现象对应：碱性水解油层消失最快（皂化不可逆），酸性次之，中性最慢。"
    ),
    listOf("氧气的实验室制取") to ExperimentEquationInfo(
        listOf(
            eq("2KMnO₄=K₂MnO₄+MnO₂+O₂↑", "加热", "试管口放棉花防粉末堵塞"),
            eq("2H₂O₂=2H₂O+O₂↑", "MnO₂", "常温催化分解")
        ), emptyList(),
        "现象对应：带火星木条复燃验满；排水法收集时气泡连续均匀再开始收集。"
    ),
    listOf("二氧化碳的实验室制取") to ExperimentEquationInfo(
        listOf(eq("CaCO₃+2HCl=CaCl₂+H₂O+CO₂↑", "", "大理石与稀盐酸")),
        listOf("CaCO₃+2H⁺=Ca²⁺+H₂O+CO₂↑"),
        "现象对应：向上排空气法收集，燃着木条熄灭验满；不用浓盐酸（挥发）不用稀硫酸（CaSO₄ 微溶包覆）。"
    ),
    listOf("氢气的实验室制取") to ExperimentEquationInfo(
        listOf(eq("Zn+H₂SO₄=ZnSO₄+H₂↑", "", "启普发生器原理")),
        listOf("Zn+2H⁺=Zn²⁺+H₂↑"),
        "现象对应：锌粒表面气泡；点燃前必须验纯，排水法或向下排空气法收集。"
    ),
    listOf("氨气的实验室制取") to ExperimentEquationInfo(
        listOf(eq("2NH₄Cl+Ca(OH)₂=CaCl₂+2NH₃↑+2H₂O", "加热", "向下排空气法，试管口棉花防对流")),
        emptyList(),
        "现象对应：湿润红色石蕊试纸变蓝验满；干燥用碱石灰，不能用浓硫酸/CaCl₂。"
    ),
    listOf("二氧化硫的实验室制取") to ExperimentEquationInfo(
        listOf(eq("Na₂SO₃+H₂SO₄(浓)=Na₂SO₄+H₂O+SO₂↑", "", "无色刺激性气体")),
        emptyList(),
        "现象对应：SO₂ 使品红褪色（加热恢复）、使酸性 KMnO₄ 褪色（还原性）；尾气 NaOH 吸收。"
    ),
    listOf("一氧化氮与二氧化氮") to ExperimentEquationInfo(
        listOf(
            eq("3Cu+8HNO₃(稀)=3Cu(NO₃)₂+2NO↑+4H₂O", "", "无色 NO，遇空气变红棕"),
            eq("Cu+4HNO₃(浓)=Cu(NO₃)₂+2NO₂↑+2H₂O", "", "红棕色 NO₂")
        ),
        listOf("3Cu+8H⁺+2NO₃⁻=3Cu²⁺+2NO↑+4H₂O", "Cu+4H⁺+2NO₃⁻=Cu²⁺+2NO₂↑+2H₂O"),
        "现象对应：稀硝酸得无色气体、瓶口变红棕（2NO+O₂=2NO₂）；浓硝酸直接得红棕色气体，溶液变蓝绿。"
    ),
    listOf("氯化氢的实验室制取") to ExperimentEquationInfo(
        listOf(eq("NaCl+H₂SO₄(浓)=NaHSO₄+HCl↑", "加热", "白雾，向上排空气法")),
        emptyList(),
        "现象对应：瓶口白雾（HCl 吸水成盐酸小液滴）；尾气用水吸收防倒吸。"
    ),
    listOf("硫化氢") to ExperimentEquationInfo(
        listOf(eq("FeS+H₂SO₄=FeSO₄+H₂S↑", "", "臭鸡蛋气味，有毒")),
        listOf("FeS+2H⁺=Fe²⁺+H₂S↑"),
        "现象对应：湿润醋酸铅试纸变黑（生成 PbS）；尾气用 NaOH 或 CuSO₄ 溶液吸收。"
    ),
    listOf("胶体") to ExperimentEquationInfo(
        listOf(eq("FeCl₃+3H₂O=Fe(OH)₃(胶体)+3HCl", "加热", "沸水中滴加饱和 FeCl₃，红褐色")),
        emptyList(),
        "现象对应：激光照射出现光亮通路（丁达尔效应）；加电解质聚沉，胶粒带电可电泳。"
    ),
    listOf("离子共存", "硫酸根离子的检验") to ExperimentEquationInfo(
        listOf(eq("BaCl₂+Na₂SO₄=BaSO₄↓+2NaCl", "", "先加稀盐酸无沉淀，再加 BaCl₂ 白色沉淀")),
        listOf("Ba²⁺+SO₄²⁻=BaSO₄↓"),
        "现象对应：先酸化排除 CO₃²⁻/SO₃²⁻ 干扰，白色沉淀不溶于盐酸证明 SO₄²⁻。"
    ),
    listOf("氯离子的检验") to ExperimentEquationInfo(
        listOf(eq("AgNO₃+NaCl=AgCl↓+NaNO₃", "", "白色沉淀不溶于稀硝酸")),
        listOf("Ag⁺+Cl⁻=AgCl↓"),
        "现象对应：先加稀硝酸酸化，再加 AgNO₃ 出现白色沉淀证明 Cl⁻。"
    ),
    listOf("铵根离子的检验") to ExperimentEquationInfo(
        listOf(eq("NH₄Cl+NaOH=NaCl+NH₃↑+H₂O", "加热", "湿润红色石蕊试纸变蓝")),
        listOf("NH₄⁺+OH⁻=NH₃↑+H₂O"),
        "现象对应：加热产生刺激性气体使湿润红色石蕊试纸变蓝，证明 NH₄⁺。"
    ),
    listOf("碳酸根与碳酸氢根鉴别", "二氧化碳与二氧化硫鉴别") to ExperimentEquationInfo(
        listOf(
            eq("Na₂CO₃+BaCl₂=BaCO₃↓+2NaCl", "", "碳酸盐与钡盐沉淀，碳酸氢盐不沉淀"),
            eq("SO₂+2H₂S=3S↓+2H₂O", "", "SO₂ 使品红褪色，CO₂ 不能")
        ),
        listOf("CO₃²⁻+Ba²⁺=BaCO₃↓"),
        "现象对应：加 BaCl₂ 有沉淀的是碳酸盐；通入品红褪色的是 SO₂，通入石灰水都变浑浊不能区分。"
    ),
    listOf("甲烷与乙烯鉴别") to ExperimentEquationInfo(
        listOf(eq("CH₂=CH₂+Br₂=CH₂BrCH₂Br", "", "乙烯使溴水褪色，甲烷不能")),
        emptyList(),
        "现象对应：使溴水/酸性 KMnO₄ 褪色的是乙烯；甲烷光照与氯气取代、油状液滴。"
    ),
    listOf("乙醇乙酸乙酸乙酯鉴别", "葡萄糖蔗糖淀粉鉴别") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "鉴别靠特征反应：乙酸使石蕊变红、乙酸乙酯分层有果香、乙醇与水互溶；葡萄糖银镜/砖红沉淀、淀粉遇碘变蓝、蔗糖水解后才显还原性。"
    ),
    listOf("指示剂", "pH的测定") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "指示剂变色是酸碱指示剂分子结构随 pH 改变的显色现象；pH 试纸不能润湿、不能伸入溶液，用玻璃棒蘸取点在试纸上比色。"
    ),
    listOf("氧化还原滴定", "高锰酸钾滴定") to ExperimentEquationInfo(
        listOf(eq("2KMnO₄+5H₂C₂O₄+3H₂SO₄=K₂SO₄+2MnSO₄+10CO₂↑+8H₂O", "", "紫红色褪去，终点微红不褪")),
        listOf("2MnO₄⁻+5H₂C₂O₄+6H⁺=2Mn²⁺+10CO₂↑+8H₂O"),
        "现象对应：滴入的 KMnO₄ 紫红色被草酸还原褪去；终点溶液呈浅粉红且半分钟不褪（自身指示剂）。"
    ),
    listOf("碘量法") to ExperimentEquationInfo(
        listOf(eq("I₂+2Na₂S₂O₃=2NaI+Na₂S₄O₆", "", "淀粉指示剂蓝色褪去为终点")),
        listOf("I₂+2S₂O₃²⁻=2I⁻+S₄O₆²⁻"),
        "现象对应：近终点加淀粉变蓝，继续滴定蓝色恰好褪去即终点。"
    ),
    listOf("莫尔法", "沉淀滴定") to ExperimentEquationInfo(
        listOf(eq("AgNO₃+NaCl=AgCl↓+NaNO₃", "", "K₂CrO₄ 指示剂，砖红色 Ag₂CrO₄ 为终点")),
        listOf("Ag⁺+Cl⁻=AgCl↓", "2Ag⁺+CrO₄²⁻=Ag₂CrO₄↓"),
        "现象对应：Cl⁻ 沉淀完全后，过量 Ag⁺ 与 CrO₄²⁻ 生成砖红色沉淀指示终点。"
    ),
    listOf("燃烧热", "盖斯定律", "焓变与键能") to ExperimentEquationInfo(
        listOf(eq("C₆H₁₂O₆(s)+6O₂(g)=6CO₂(g)+6H₂O(l)", "", "燃烧热 ΔH<0，量热计测温升")),
        emptyList(),
        "现象对应：温度升高量对应放热量；盖斯定律：反应热只与始末状态有关、与途径无关。"
    ),
    listOf("催化剂对平衡") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "催化剂同等程度改变正逆速率、缩短达平衡时间，不改变平衡位置与转化率——曲线更陡但平台高度相同。"
    ),
    listOf("温度对电离", "同离子效应", "缓冲") to ExperimentEquationInfo(
        listOf(eq("CH₃COOH⇌CH₃COO⁻+H⁺", "", "升温电离程度增大；加醋酸钠抑制电离")),
        listOf("CH₃COOH⇌CH₃COO⁻+H⁺"),
        "现象对应：升温 pH 减小（电离吸热）；加入同离子 pH 增大，缓冲溶液加少量酸碱 pH 基本不变。"
    ),
    listOf("晶体", "晶胞", "重结晶", "溶解度") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "结晶/重结晶是物理过程（溶解度随温度变化）；晶胞计算用均摊法：顶角 \\frac{1}{8}、棱 \\frac{1}{4}、面心 \\frac{1}{2}、体心 1。"
    ),
    listOf("纸层析") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "层析是物理分离（各组分在固定相/流动相中分配不同）；色素带顺序与溶解度、吸附性有关，滤液细线不能浸入层析液。"
    ),
    listOf("海水提镁") to ExperimentEquationInfo(
        listOf(
            eq("MgCl₂+Ca(OH)₂=Mg(OH)₂↓+CaCl₂", "", "石灰乳沉淀 Mg²⁺"),
            eq("Mg(OH)₂+2HCl=MgCl₂+2H₂O", "", "盐酸溶解"),
            eq("MgCl₂=Mg+Cl₂↑", "熔融通电", "电解熔融氯化镁")
        ),
        listOf("Mg²⁺+2OH⁻=Mg(OH)₂↓"),
        "现象对应：加石灰乳得白色沉淀，过滤、加盐酸、蒸发结晶、脱水、电解得镁。"
    ),
    listOf("海带提碘") to ExperimentEquationInfo(
        listOf(eq("2KI+Cl₂=2KCl+I₂", "", "氧化 I⁻ 为 I₂，萃取富集")),
        listOf("2I⁻+Cl₂=2Cl⁻+I₂"),
        "现象对应：通氯气后溶液变棕黄，加 CCl₄ 振荡下层紫红即碘被萃取。"
    ),
    listOf("侯氏制碱") to ExperimentEquationInfo(
        listOf(
            eq("NaCl+NH₃+CO₂+H₂O=NaHCO₃↓+NH₄Cl", "", "先通 NH₃ 再通 CO₂，析出 NaHCO₃"),
            eq("2NaHCO₃=Na₂CO₃+H₂O+CO₂↑", "加热", "煅烧得纯碱，CO₂ 循环利用")
        ),
        listOf("Na⁺+HCO₃⁻=NaHCO₃↓"),
        "现象对应：饱和食盐水通氨、通二氧化碳后析出白色 NaHCO₃ 晶体（溶解度较小）。"
    ),
    listOf("合成氨") to ExperimentEquationInfo(
        listOf(eq("N₂+3H₂⇌2NH₃", "高温高压催化剂", "ΔH<0，气体分子数减小")),
        emptyList(),
        "现象对应：升温转化率降低但速率加快，加压转化率升高；工业取 400~500 ℃、10~30 MPa 兼顾速率与产率。"
    ),
    listOf("接触法", "硫酸工业") to ExperimentEquationInfo(
        listOf(
            eq("4FeS₂+11O₂=2Fe₂O₃+8SO₂", "高温", "沸腾炉造气"),
            eq("2SO₂+O₂⇌2SO₃", "催化剂加热", "接触室催化氧化"),
            eq("SO₃+H₂O=H₂SO₄", "", "98.3% 浓硫酸吸收")
        ), emptyList(),
        "现象对应：三阶段造气—催化氧化—吸收；SO₃ 用浓硫酸吸收防酸雾，尾气氨水吸收。"
    ),
    listOf("配合物") to ExperimentEquationInfo(
        listOf(eq("FeCl₃+3KSCN=Fe(SCN)₃+3KCl", "", "血红色配合物；CuSO₄ 加氨水深蓝色")),
        listOf("Fe³⁺+3SCN⁻=Fe(SCN)₃", "Cu²⁺+4NH₃=[Cu(NH₃)₄]²⁺"),
        "现象对应：颜色显著加深/改变即配合物生成，如 [Cu(NH₃)₄]²⁺ 深蓝色、Fe(SCN)₃ 血红色。"
    ),
    listOf("分子结构", "杂化", "氢键") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "结构模型实验无化学反应；价层电子对互斥（VSEPR）判构型：CH₄ 正四面体、NH₃ 三角锥、H₂O V 形、CO₂ 直线；氢键使 HF/NH₃/H₂O 沸点反常高。"
    ),
    listOf("核磁", "红外", "质谱", "燃烧法", "同分异构", "合成路线") to ExperimentEquationInfo(
        emptyList(), emptyList(),
        "谱图/推断类实验以识图与逻辑推断为主：核磁峰组数=等效氢种类、峰面积比=氢个数比；质谱最大质荷比=相对分子质量；燃烧法由 CO₂/H₂O 质量定 C/H 个数。"
    )
)

/** 取实验方程式信息：数据字段优先，其次关键词精选，最后按类别给诚实说明（不空）。 */
fun experimentEquationInfo(item: Experiment): ExperimentEquationInfo {
    if (item.equations.isNotEmpty() || item.ionicEquations.isNotEmpty()) {
        return ExperimentEquationInfo(
            equations = item.equations,
            ionicEquations = item.ionicEquations,
            phenomenonNote = item.equationsNote.ifBlank { item.phenomena }
        )
    }
    // 数据明确标注无方程式（如物理分离/谱图类 equationsNote）时以数据为准，
    // 不用精选规则硬凑方程式
    if (item.equationsNote.isNotBlank()) {
        return ExperimentEquationInfo(
            emptyList(), emptyList(), phenomenonNote = item.equationsNote
        )
    }
    for ((keywords, info) in RULES) {
        if (keywords.any { item.name.contains(it) }) return info
    }
    return ExperimentEquationInfo(
        emptyList(), emptyList(),
        "本实验以观察与操作为主，现象：" + item.phenomena.ifBlank { "见实验现象栏" }
    )
}
