package com.tifen.review.data

/**
 * 线A（2026-12-16 vivo X100 截图台账）展示层清洗：
 * 数据层保留内部备注可查（answerNote / figureNote / note / source 原文不动），
 * 用户可见表面只显示清洗后的标题、分值与解析，不外露核查话术。
 */

/** 分值格式化：整数不带小数（100 而非 100.000），小数去尾零至多保留两位（1.5、1.25）。
 *  根因：此前 "%g".format(100.0) 按 6 位有效数字输出 100.000、3.0 输出 3.00000。 */
fun formatScore(v: Double): String {
    if (v.isNaN() || v.isInfinite()) return "0"
    val rounded = kotlin.math.round(v * 100) / 100.0
    return if (rounded == rounded.toLong().toDouble()) {
        rounded.toLong().toString()
    } else {
        String.format(java.util.Locale.US, "%.2f", rounded).trimEnd('0').trimEnd('.')
    }
}

/** 试卷标题清洗：去掉来源备注括号（小红书图片套卷14张 / 抖音公开帖等）与文件扩展名。
 *  只改展示，不改 filename 本身（下载路径与答案匹配仍用原文）。 */
fun cleanPaperTitle(filename: String): String {
    var s = filename.trim()
    s = s.replace(Regex("\\.(pdf|PDF|docx?|DOCX?)$"), "")
    s = s.replace(
        Regex("（[^（）]*(?:小红书|抖音|图片套卷|公开帖|OCR入库|图片套卷\\d+张)[^（）]*）"), ""
    )
    s = s.replace(Regex("\\([^()]*(?:小红书|抖音|图片套卷|公开帖)[^()]*\\)"), "")
    return s.trim().ifBlank { filename }
}

/** 年份+省份拼标题防重复：province 已以年份开头时不再重复拼「2027年2027…」。 */
fun paperTitle(year: Int, province: String, subject: String): String {
    val prov = province.trim()
    val head = when {
        year <= 0 -> prov
        prov.startsWith(year.toString()) -> prov
        prov.isBlank() -> "${year}年"
        else -> "${year}年$prov"
    }
    return if (subject.isBlank()) head else "$head $subject"
}

/** 选项图缺失题：不得以「图A（选项图缺失）」出现在演练/作答/匹配表面。 */
fun hasMissingOptionFigure(options: List<String>): Boolean =
    options.any { it.contains("选项图缺失") }

fun DoableQuestion.hasMissingOptionFigure(): Boolean = hasMissingOptionFigure(options)
fun StructuredQuestion.hasMissingOptionFigure(): Boolean = hasMissingOptionFigure(options)

/**
 * 解析展示清洗：去掉开头的核查/来源话术前缀段
 * （如「双验（自制参考答案）：」「官方答案核对+独立复算：」「原答案核对+独立作答一致：」），
 * 只剥第一段且该段含明确内部标记、长度受限时才剥，正文内容不动。
 */
fun cleanAnalysisForDisplay(analysis: String): String {
    var s = analysis.trim()
    // 连续剥至多两段前缀（如「自制参考答案：独立复算：…」）
    repeat(2) {
        val idx = listOf(s.indexOf('：'), s.indexOf(':')).filter { it in 1..60 }.minOrNull()
            ?: return s
        val head = s.substring(0, idx)
        val markers = listOf(
            "复算", "核对", "双验", "自制参考", "官方答案", "原答案", "独立作答",
            "独立复核", "参考范文核对", "原解析", "官方参考答案", "答案核对"
        )
        if (markers.none { head.contains(it) }) return s
        // 前缀段不能含句号（那是正文首句）；分号分隔的每段都须是话术
        // （如「双验：官方答案D；独立复算：…」分两轮剥）
        if (head.contains('。')) return s
        val segs = head.split('；', ';')
        if (segs.size > 1 && segs.any { seg -> markers.none { seg.contains(it) } }) return s
        s = s.substring(idx + 1).trim()
    }
    return s
}

/** 题干展示清洗：图示转述标签改中性说法，内容（图数据）保留。 */
fun cleanStemForDisplay(stem: String): String = stem
    .replace("选项图文字转述：", "选项图说明：")
    .replace("文字转述：", "图示说明：")
    .replace("（转述：", "（图示说明：")

/** 来源展示清洗：社交平台来源备注不进用户表面，其余来源原文保留。 */
fun cleanSourceForDisplay(source: String): String {
    val s = source.trim()
    if (s.contains("小红书") || s.contains("抖音公开帖") || s.contains("图片套卷")) return ""
    return s
}
