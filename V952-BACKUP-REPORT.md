# v9.52 Lane F：设置 JSON 备份与恢复（分支 v952-backup，基线 origin/main 39a8f6c）

需求（Victoria 2026-12-12 14:44 定案、14:45 确认导入策略）：不用自建登录云同步，
设置里 JSON 备份/恢复本机进度；导入默认合并去重取最大值，覆盖为备选；
不含 API Key/密码。双端一致 schema，可跨端互导。

## 现有本机数据核查（落码前实测）

iOS（UserDefaults）：favQuestions/wrongQuestions/favPapers（收藏/错题/试卷收藏 id 集）、
studiedModules（已学模块=学习进度）、generatedSets（合成套题）、questionRefCounts（引用次数）、
textbooks（教材记录）、downloadRecords（下载记录）、browserHistory/browserFavorites/browserTabs、
photoSolveProvider/photoSolveApiModel（设置）、photoSolveApiKey（密钥，排除）。
安卓（DataStore studybot）：fav_questions/wrong_questions/fav_papers、synthetic_sets_json、
question_ref_counts_json、search_engine、browser_history/browser_bookmarks、
photo_solve_provider/photo_solve_model、photo_solve_api_key（排除）；
教材/下载为目录文件、已学模块安卓无原生存储。
双端演练均为内存态、无持久化演练记录（schema 预留 drillRecords，导入非空专用键保存不丢失）。

## 双端实现位置

iOS：
- `ios/StudyBot/Backup.swift`（新增，已登记 pbxproj）：跨端模型/canonical/checksum/
  全量校验/合并引擎 + BackupStore 本机白名单读写/导出文件（Documents/Backups）。
- `TextbookBrowserProfileViews.swift` SettingsView 新增「备份与恢复」区：导出生成 JSON +
  ShareLink 保存/分享（复用 PDF 分享机制风格）；导入 fileImporter（document picker，.json）
  → 校验 → confirmationDialog 展示导出时间/平台/App 版本/各条数 → 合并恢复（推荐）/
  覆盖恢复/取消；浏览器搜索引擎改持久化 browserSearchEngine（bing/baidu）供备份。
- `Stores.swift`：questionRefCounts 字面量 `[]`→`[:]`（协调人 main 修复同款，合入以其为准）；
  FavoritesStore.applyBackupFields / DownloadManager.applyBackupRecords（不触碰 apiKey）。

安卓：
- `data/Backup.kt`（新增）：同 schema 引擎 + BackupStore（白名单逐项读 DataStore/目录文件，
  单次 DataStore edit 原子写入；导出文件 externalFiles/backups + FileProvider 分享，
  与 PdfExport.sharePdfIntent 同风格）。
- `ui/screens/ProfileScreen.kt` SettingsScreen 新增「备份与恢复」：导出走 SAF
  CreateDocument(application/json) 保存到用户所选位置 + 分享备份（FileProvider chooser）；
  导入走 SAF OpenDocument → 校验 → AlertDialog 摘要 → 合并（推荐）/覆盖/取消。
- `data/Repository.kt`：Store 键开放给 Backup.kt + 新增保留键（studied_modules_json、
  textbooks_json、download_records_json、drill_records_json、browser_history_json、
  browser_tabs_json）保存本端无原生 UI 的跨端字段，导出并入、导入写入不丢失；
  snapshotPrefs/editPrefs 原子事务助手。
- `ui/screens/SearchScreen.kt`：SyntheticSet 新增 questionIds/id（旧数据缺省兼容），
  生成套卷时登记题目 id 与 UUID，备份合成套题不再丢题单。

## 备份格式（schema v1，双端逐字一致）

顶层：format="studybot-backup"、schemaVersion=1、exportedAt（ISO8601 UTC）、
appVersion（运行时读取）、platform（ios/android）、notice（明示不含 API Key/密码/验证码，
教材/下载/合成 PDF 文件本身不在备份内仅含记录）、summary（11 类条数）、data、checksum。
checksum = "sha256:" + SHA-256(canonical(data))；canonical 为固定字段序、无空白、
字符串最小转义的确定性序列化，双端同一算法（样本 canonical 与 checksum 已与
Python 镜像三方核对一致：10f649c8…b8ff5）。
data 白名单字段：favoriteQuestionIds、wrongQuestionIds、favoritePaperIds、
studiedModuleIds、questionRefCounts、generatedSets{id,name,questionIds,count,
createdAtEpochMs,filename}、textbooks{id,name,filename,size,importedAtEpochMs}、
downloadRecords{id,title,group,filename,size,downloadedAtEpochMs}、
drillRecords{id,paperId,score,totalScore,finishedAtEpochMs}、
browserHistory{url,visitedAtEpochMs}、browserFavorites、browserTabs、
settings{apiProvider,apiModel,searchEngine}。
严禁密钥：代码层白名单逐项构造、绝不整包 dump UserDefaults/DataStore；
photoSolveApiKey / photo_solve_api_key 不读取、不写入，导入永不改动本机 Key；
导入文件即使混入 apiKey 等字段也被白名单解码忽略（自测覆盖）。
文件名只存 basename，不泄露本机绝对路径。

## 合并规则（默认，逐字段；覆盖为备选）

- 收藏/错题/试卷收藏/已学模块/浏览器收藏/浏览器标签：集合并集去重。
- 引用次数 questionRefCounts：同题取 max（重复导入幂等，不重复计数）。
- 合成套题：同 id 合并，count/createdAt 取 max、questionIds 并集、名称/文件名取较新一条。
- 教材记录：同 id，size/importedAt 取 max、名称/文件名取较新。
- 下载记录：同 id，size/downloadedAt 取 max、标题/分组/文件名取较新。
- 演练记录：同 id，score/totalScore 取 max（最高分保留）、finishedAt 取较新。
- 浏览器历史：同 url 访问时间取较新，保留最近 200 条。
- 设置项：字符串无 max 语义，合并时本机非空优先、本机为空才用导入值。
- 覆盖：白名单字段整体以导入值替换（空即清空），覆盖前自动生成
  「StudyBot覆盖前自动备份-时间戳.json」并提示文件名/可分享；API Key 仍不触碰。

## 校验与失败保护

导入先全量校验再写入：文件 ≤20MB、format 标记、schemaVersion=1（不兼容明确报错）、
字段合法性（空 id/负数/搜索引擎枚举）、checksum 匹配、summary 条数与内容一致；
任一失败中文报错且现有数据未改动。写入：安卓单次 DataStore edit 原子事务；
iOS 全部编码先行再落盘，异常回滚导入前快照。UI 系统语义色/字体，深色与
Dynamic Type 随系统，文案简体中文，按钮 ≥44pt/dp。

## 验证（未真机、未云编译——CI 合入 main 时触发）

- 安卓引擎纯逻辑 kotlinc harness 实跑 18/18 PASS：canonical 逐字、checksum 与
  Python 镜像一致、导出文件头含 schemaVersion/notice 且无 apiKey 字段、往返校验、
  合并（并集/max/较新/幂等）、损坏 checksum/版本不兼容/摘要不一致/非 JSON/
  非备份格式/非法字段 6 类拒绝、注入 apiKey 字段被忽略。
- 同覆盖新增 JVM 单测 `BackupEngineTest.kt`（5 用例）随 CI 跑。
- Python 镜像 canonical/checksum/合并抽查 PASS。
- 本地 Gradle 因 daemon 环境异常未能跑（非代码报错），iOS 无本地 swiftc；
  双端括号平衡与 HEAD 一致（既有 -1 为字符串内括号）。
- 真机导出/导入点验待最终版，不声称已验。

未动：v8.3、18 道三电荷、PDF 生成/分享机制、匹配算法、题目数据。未发包，未合入 main。
