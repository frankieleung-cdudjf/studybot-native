package com.tifen.review.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material.icons.filled.BookmarkBorder
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.ErrorOutline
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.tifen.review.data.DoableQuestion
import com.tifen.review.data.cleanAnalysisForDisplay
import com.tifen.review.data.cleanStemForDisplay
import com.tifen.review.data.hasMissingOptionFigure
import com.tifen.review.ui.LatexText
import com.tifen.review.ui.screens.FigureSvgView

@Composable
fun LoadingView(text: String = "加载中…") {
    Column(
        modifier = Modifier.fillMaxWidth().padding(32.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        CircularProgressIndicator()
        Spacer(Modifier.height(12.dp))
        Text(text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onBackground)
    }
}

@Composable
fun EmptyHint(text: String) {
    Text(
        text,
        modifier = Modifier.fillMaxWidth().padding(24.dp),
        style = MaterialTheme.typography.bodyMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant
    )
}

@Composable
fun SectionTitle(text: String) {
    Text(
        text,
        modifier = Modifier.padding(
            start = UiTokens.screenPadding, end = UiTokens.screenPadding,
            top = UiTokens.sectionGap, bottom = 10.dp
        ),
        style = MaterialTheme.typography.titleLarge,
        color = MaterialTheme.colorScheme.onBackground
    )
}

/** 页级大标题（习题/教材/搜索/我的/浏览器/演示统一大字层级）。 */
@Composable
fun ScreenTitle(text: String, subtitle: String? = null) {
    Column(
        Modifier.padding(
            start = UiTokens.screenPadding, end = UiTokens.screenPadding,
            top = 18.dp, bottom = 6.dp
        )
    ) {
        Text(text, style = MaterialTheme.typography.headlineLarge, color = MaterialTheme.colorScheme.onBackground)
        if (!subtitle.isNullOrBlank()) {
            Text(
                subtitle,
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 2.dp)
            )
        }
    }
}

/**
 * 通用做题卡：单选点选 / 填空输入 / 判分 / 解析默认折叠 / 收藏。
 * [onWrong] 在判错时回调（写入错题集）；[isFav]/[onToggleFav] 由调用方接 DataStore。
 * 主观题（无选项）不自动判分：显示答案核对，答完可自评对错。
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun QuestionCard(
    q: DoableQuestion,
    isFav: Boolean,
    onToggleFav: () -> Unit,
    onWrong: (DoableQuestion) -> Unit,
    modifier: Modifier = Modifier,
    // 考点匹配多选：勾选框进卡片头行（此前在卡外漂浮、与卡错位）；
    // footer（单题 PDF 行等）进卡片底部，不再与卡片分离漂浮。
    selectionChecked: Boolean? = null,
    onSelectionChange: ((Boolean) -> Unit)? = null,
    footer: (@Composable () -> Unit)? = null
) {
    var selected by remember(q.id) { mutableStateOf<String?>(null) }
    var fillText by remember(q.id) { mutableStateOf("") }
    var submitted by remember(q.id) { mutableStateOf(false) }
    var selfCorrect by remember(q.id) { mutableStateOf<Boolean?>(null) }
    var showAnalysis by remember(q.id) { mutableStateOf(false) }

    val correct: Boolean? = when {
        !submitted -> null
        q.isChoice -> selected?.trim()?.uppercase()?.firstOrNull() == q.answer.trim().uppercase().firstOrNull()
        else -> selfCorrect
    }

    Card(
        modifier = modifier.fillMaxWidth()
            .padding(horizontal = UiTokens.screenPadding, vertical = 6.dp),
        shape = RoundedCornerShape(UiTokens.groupRadius),
        colors = glassCardColors(),
        border = glassCardBorder(),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(Modifier.padding(UiTokens.cardPadding)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (selectionChecked != null && onSelectionChange != null) {
                    Checkbox(
                        checked = selectionChecked,
                        onCheckedChange = onSelectionChange,
                        modifier = Modifier.size(44.dp)
                    )
                }
                Text(
                    "${q.no}. （${q.type}）",
                    style = MaterialTheme.typography.labelLarge,
                    color = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.weight(1f)
                )
                IconButton(onClick = onToggleFav, modifier = Modifier.size(44.dp)) {
                    Icon(
                        if (isFav) Icons.Filled.Bookmark else Icons.Filled.BookmarkBorder,
                        contentDescription = if (isFav) "取消收藏" else "收藏",
                        tint = if (isFav) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
            // v9.1：题干/解析可能含 $...$ 行内公式，转 Unicode 后再显示
            LatexText(cleanStemForDisplay(q.stem), style = MaterialTheme.typography.bodyLarge)
            // 题图真渲染（2026-12-12 修复：图依赖题此前无图）
            if (q.figure.isNotBlank()) {
                Spacer(Modifier.height(8.dp))
                FigureSvgView(q.figure)
            }
            // figureNote 为内部图源备注，不进作答表面（线A）
            Spacer(Modifier.height(8.dp))

            if (q.hasMissingOptionFigure()) {
                Text("本题选项为图形，暂缺，暂不可作答。",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            } else if (q.isChoice) {
                q.options.forEach { opt ->
                    val letter = opt.trim().firstOrNull()?.toString() ?: ""
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(min = 48.dp)
                            .clip(RoundedCornerShape(14.dp))
                            .background(
                                if (selected == letter)
                                    MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.65f)
                                else androidx.compose.ui.graphics.Color.Transparent
                            )
                            .selectable(
                                selected = selected == letter,
                                onClick = { if (!submitted) selected = letter },
                                role = Role.RadioButton
                            )
                            .padding(horizontal = 6.dp, vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        // 整行可点（selectable），圆钮只作指示不单独占 48dp 热区，
                        // 视觉尺寸回归苹果风小圆钮；选项文案 weight 换行不溢出。
                        RadioButton(selected = selected == letter, onClick = null)
                        Spacer(Modifier.size(6.dp))
                        LatexText(opt, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
                    }
                }
            } else {
                OutlinedTextField(
                    value = fillText,
                    onValueChange = { fillText = it },
                    label = { Text("输入答案（主观题作答后点核对）") },
                    enabled = !submitted,
                    modifier = Modifier.fillMaxWidth(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Text)
                )
            }

            Spacer(Modifier.height(8.dp))
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Button(
                    onClick = {
                        if (q.isChoice && selected == null) return@Button
                        submitted = true
                        if (q.isChoice && selected?.trim()?.uppercase()?.firstOrNull() != q.answer.trim().uppercase().firstOrNull()) {
                            onWrong(q)
                        }
                    },
                    enabled = !submitted && (q.isChoice && selected != null || !q.isChoice),
                    modifier = Modifier.heightIn(min = 44.dp)
                ) { Text(if (submitted) "已提交" else "提交判分") }
                if (submitted && !q.isChoice) {
                    TextButton(onClick = { selfCorrect = true }, modifier = Modifier.heightIn(min = 44.dp)) { Text("我做对了") }
                    TextButton(onClick = { selfCorrect = false; onWrong(q) }, modifier = Modifier.heightIn(min = 44.dp)) { Text("我做错了") }
                }
                if (submitted) {
                    val icon = if (correct == true) Icons.Filled.CheckCircle else Icons.Filled.ErrorOutline
                    val label = when (correct) {
                        true -> "正确"
                        false -> "错误，答案：${q.answer}"
                        null -> "请自评"
                    }
                    Icon(icon, contentDescription = null, tint = if (correct == true) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.error)
                    LatexText(label, style = MaterialTheme.typography.bodyMedium)
                }
            }

            TextButton(
                onClick = { showAnalysis = !showAnalysis },
                modifier = Modifier.heightIn(min = 44.dp)
            ) {
                Text(if (showAnalysis) "收起解析" else "查看解析")
                Icon(if (showAnalysis) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore, contentDescription = null)
            }
            AnimatedVisibility(
                visible = showAnalysis,
                enter = expandVertically(uiSpring()) + fadeIn(uiSpring()),
                exit = shrinkVertically(uiSpring()) + fadeOut(uiSpring())
            ) {
                LatexText(
                    cleanAnalysisForDisplay(q.analysis).ifBlank { "暂无解析，参考答案：${q.answer}" },
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            if (footer != null) {
                Spacer(Modifier.height(4.dp))
                footer()
            }
        }
    }
}
