# 「见原卷」文案清零 + 图随题走（线D，2026-12-13）

基线：origin/main 16a302e（917 套 / 12777 模拟题；含真题全库 17011 题）。

## 扫描计数（shared-data 单镜像）
- 「见原卷/原卷图/见原图」类文案题：1983 题
  （模拟 994 + 真题 989 量级；英语 813、物理 745、化学 203、生物 155、数学 68 量级）
- 其中已有 figure：681 题；无图：1302 题
  - 已登记 unable：445 题
  - 未登记：857 题 = 英语短文依赖 811 + 非英语 47（另 2 英语有图仍缺短文）
- answerNote 含文案文件 132 个；papers-index note 22 处；
  mock/papers index.json 文案 44 + 75 处。

## 清除与补图
- 清除字段 2252 处（题干/选项/答案/解析），answerNote 132 文件，
  index.json 2 文件，papers-index note 22 处；括号内转述的图/表数据保留，
  题头改「图示数据：/表数据：」，不丢数据。
- 纯选项图选项（只剩字母）32 个改明示「图A（选项图缺失）」等。
- 按题干数据重绘 SVG 补图 24 题（scripts/yuanjuan_redraws.py：
  层析/曲线/流程/数据表/受力/原电池/原子结构/直方图/酶曲线/有丝分裂/
  细胞周期/奇函数图象/程序框图等，定性图内标注「示意」）。
- figureSvg 别名字段归一到 figure 5 题（此前双端不渲染，图不随题）。
- 无法忠实重绘新登记 unable 10 题（催化历程/装置图/离子液体结构/
  转化率曲线/MOF 原理/实验图例/波长表/选项图象/合成路线等，原因见
  figure-packs/*-unable.json）；其余 13 题为解析/答案出处文案或作图小问，
  无需配图，只清文案（作图题不预置答案图）。
- 全部 unable 题（1081）写入 figureNote 缺图说明随题显示；
  英语 813 题写入缺材料说明（短文未收录，保留标题/概要）。
  figureNote 合计 1894 题。

## 渲染路径核查（图随题走）
- iOS：考点匹配/单题作答 ExerciseViews.QuestionPracticeView、
  整卷预览 SearchViews.StructuredPreviewQuestionRow（题目+答案两模式）、
  演练 ExamQuestionRow、单题/套卷 PDF Stores.swift 矢量绘制 figure；
  本次新增 figureNote 在以上四处显示，Models 新增字段解码与传递。
- Android：QuestionCard（匹配/收藏/习题）、SearchScreen 整卷预览与演练、
  PdfExport 单题/套卷 PDF；本次新增 figureNote 显示与模型字段。
- 三镜像 JSON 1139 个共同文件逐字节一致（shared-data / android assets /
  ios Resources）。

## 闸门
- scripts/clean_yuanjuan_phrase.py --gate：三镜像全部 JSON 扫
  「见原卷|原卷图(非图片/图面)|见原图」，0 处通过，再现退出码 1。
- scripts/figure_audit.py --gate 同步拦截该文案（入库闸门）。
- figure_audit 全库：total=17130 figdep=4160 withfig=3151
  unable=1081 missing=0。
- 清理脚本幂等：二次运行 0 变更。

## 未清范围（明示）
- 历史报告 *.md 中的「见原卷」为当时记录，未改；闸门范围为数据 JSON。
- 「原卷」单独词（如原卷印刷、预览页「原卷」在线 PDF 页签）保留，
  非指向找图的文案。
- 英语 813 题短文仍未收录（已明示缺材料），需后续补短文或下架，
  本线不编造短文。
- unable 1081 题仍无图（已明示缺图原因），待取得题图后重绘。
