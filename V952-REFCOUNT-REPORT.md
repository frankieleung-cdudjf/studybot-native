# v9.52 Lane E：考点匹配引用次数标注（分支 v952-refcount，基线 origin/main c1df6ad）

需求（Victoria 2026-12-12 14:30）：匹配列表每行右侧小字「已引用 N 次」/「未引用」双端统一；
单题下载 PDF 成功 +1、批量生成套卷选入每题 +1、仅预览不计、失败不计；
按题 ID 持久化跨重启；成功后回列表实时 +1。

## 双端落码（5 文件，+91/−13）

iOS：
- `ios/StudyBot/Stores.swift` FavoritesStore：`@Published questionRefCounts: [String:Int]`；
  UserDefaults key `questionRefCounts`（JSON Data，init 读/save 写）；
  `refCount(for:)` / `refCountLabel(for:)`（N>0「已引用 N 次」，0「未引用」）/
  `recordQuestionReferences(ids:)`（同批重复 id 去重、空 id 跳过、save 持久化）。
  计数不随 clearLearningRecords 清零（该函数未动）。
- `ios/StudyBot/SearchViews.swift` TopicMatchView：行右侧「单题PDF」按钮包入尾随 VStack
  （宽 72），下方 caption2/secondary 小字显示 refCountLabel；
  `registerPDF` 成功分支（guard 之后、addGeneratedSet 后）调
  `recordQuestionReferences(ids: questions.map { $0.id })`——单题与套卷共用入口。
- `ios/StudyBot/ExerciseViews.swift` QuestionPracticeView.exportSinglePDF：guard 成功、
  addGeneratedSet 后 `recordQuestionReferences(ids: [question.id])`
  （顺手一致：预览页导出同样计，从错题/收藏等入口进同一页导出亦计）。

安卓：
- `android/.../data/Repository.kt` Store：DataStore key `question_ref_counts_json`
  （{题id:次数} JSON 字符串）；`decodeRefCounts`（容错、滤空 key/非正数）；
  `refCountsFlow(ctx)`；`recordQuestionReferences(ctx, ids)`（distinct 去重、
  DataStore edit 原子事务，Flow 发射驱动列表刷新）。新增 import encodeToString。
- `android/.../ui/screens/SearchScreen.kt` MatchingTab：
  `refCounts by Store.refCountsFlow(context).collectAsState(...)`；
  `registerPdf` 的 `res.isSuccess` 分支内（saveSynthetic 后）调
  `Store.recordQuestionReferences(context, questions.map { it.id })`；
  结果行「单题 PDF 下载」改为 Row，右侧 labelSmall/onSurfaceVariant 小字
  「已引用 N 次」/「未引用」。预览为卡片内嵌，无额外触发入口。

触发点语义：计数调用只在 PDF 生成成功分支（iOS guard 成功后 / 安卓 isSuccess 内），
失败与仅预览路径无调用；合成套题页对已有 PDF 的分享/保存/打开不计数。
实时刷新：iOS @Published 变更重绘列表；安卓 DataStore Flow 发射新 map 重组。

## 验证（静态 + 逻辑自测，未真机、未云编译——CI 仅 main push 触发，合入时编译）

9 场景镜像逻辑自测 9/9 PASS：首次「未引用」；单题成功→「已引用 1 次」；再点→2 次；
套卷 3 题各 +1 其余不变；失败/预览无调用数字不变（结构核查：全仓仅 3 处调用点，
均在成功分支）；持久化往返重启保留；同批重复 id 只 +1、空 id 跳过；文案双端统一。
另：5 文件括号平衡与 HEAD 一致；favorites 在 TopicMatchView/QuestionPracticeView
均为 @EnvironmentObject 现有注入；安卓 Row/Spacer/Alignment/MaterialTheme 均已 import。

未动：PDF 生成器与答案置末、分享/保存、合成套题登记、匹配算法、题目数据、
18 道三电荷、v8.3。未发包，未合入 main。
