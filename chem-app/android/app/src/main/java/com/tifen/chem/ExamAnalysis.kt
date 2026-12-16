package com.tifen.chem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.School
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp

/**
 * 考场视角全解析（实验详情下方专门区域，不堆进 3D 模型）：
 * 每条五段「问题 → 具体回答 → 原理 → 易错点 → 变式」，点开才看回答。
 * 现代安卓写法：Material3 Card/TextButton、系统字体缩放（typography）、
 * 无固定高度（大字体不裁切）、触控区 ≥48dp。
 */
@Composable
fun ExamAnalysisSection(experimentId: String) {
    val items = remember(experimentId, ParityData.loaded) {
        ParityData.examItems(experimentId)
    }
    if (items.isEmpty()) return
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(
                Icons.Filled.School, contentDescription = null,
                tint = Palette.Teal, modifier = Modifier.size(22.dp)
            )
            Spacer(Modifier.size(8.dp))
            Text(
                "考场视角全解析 · ${items.size} 问",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold, color = Palette.TextMain,
                modifier = Modifier.weight(1f)
            )
        }
        Text(
            "先自己想，再点开看回答、原理与易错点。",
            style = MaterialTheme.typography.bodySmall, color = Palette.Muted
        )
        items.forEachIndexed { index, item ->
            ExamAnalysisCard(index + 1, item)
        }
    }
}

@Composable
private fun ExamAnalysisCard(number: Int, item: ExamAnalysisItem) {
    var expanded by remember(item.question) { mutableStateOf(false) }
    Card(
        colors = CardDefaults.cardColors(containerColor = Palette.Surface),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(Modifier.padding(horizontal = 16.dp, vertical = 8.dp)) {
            Row(
                verticalAlignment = Alignment.Top,
                modifier = Modifier.fillMaxWidth()
            ) {
                Surface(
                    color = Palette.Teal.copy(alpha = 0.16f),
                    shape = MaterialTheme.shapes.small
                ) {
                    Text(
                        item.type.ifBlank { "考场问" },
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.Bold, color = Palette.Teal,
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                    )
                }
                Spacer(Modifier.size(10.dp))
                ChemText(
                    subFormula(item.question), color = Palette.TextMain,
                    fontSize = MaterialTheme.typography.bodyLarge.fontSize,
                    fontWeight = FontWeight.SemiBold,
                    lineHeight = MaterialTheme.typography.bodyLarge.lineHeight,
                    modifier = Modifier.weight(1f).padding(top = 2.dp)
                )
            }
            TextButton(
                onClick = { expanded = !expanded },
                modifier = Modifier.heightIn(min = 48.dp)
                    .semantics {
                        contentDescription =
                            "第 $number 问，${if (expanded) "收起" else "展开"}回答"
                    }
            ) {
                Text(if (expanded) "收起" else "看回答")
                Icon(
                    if (expanded) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore,
                    contentDescription = null, modifier = Modifier.size(20.dp)
                )
            }
            AnimatedVisibility(
                visible = expanded,
                enter = expandVertically() + fadeIn(),
                exit = shrinkVertically() + fadeOut()
            ) {
                Column {
                    HorizontalDivider(color = Palette.Stroke)
                    ExamField("具体回答", item.answer)
                    ExamField("原理", item.principle)
                    ExamField("易错点", item.pitfall)
                    ExamField("变式", item.variant)
                    Spacer(Modifier.height(6.dp))
                }
            }
        }
    }
}

@Composable
private fun ExamField(title: String, body: String) {
    if (body.isBlank()) return
    Column(Modifier.fillMaxWidth().padding(top = 10.dp)) {
        Text(
            title, style = MaterialTheme.typography.labelLarge,
            fontWeight = FontWeight.Bold, color = Palette.Teal
        )
        Spacer(Modifier.height(3.dp))
        ChemText(
            subFormula(body), color = Palette.TextMain,
            fontSize = MaterialTheme.typography.bodyLarge.fontSize,
            lineHeight = MaterialTheme.typography.bodyLarge.lineHeight
        )
    }
}
