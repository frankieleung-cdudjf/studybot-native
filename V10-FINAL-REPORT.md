# StudyBot v10 最终收尾报告（2026-12-14）

版本：双端 10.0.0（build/versionCode 4）。

## 已修复（P0 清单）
1. 版本号双端 9.2.0→10.0.0。
2. 向量/题库包打不开：安卓下载后「打开」解析 List<BankQuestion> 页内列表，空/坏包删文件报错可重下；Models.kt figure 容错（字符串/数组/null/缺失）；iOS manifest 三镜像删 chitoh 0 题包、空数组落 parseError 不转圈、下载完成校验 HTTP 2xx+JSON 非空数组试解析（失败不落盘不标 done）、重新下载先删旧、下载管理页题库 JSON 打开入口、内置包 bytes=279042。
3. FigureSVGView 串图：Coordinator 记录 html，变化 reload。
4. 胶囊跨 Tab 残留：selection 变化重置 isHidden/lastOffset；隐藏时 allowsHitTesting(false)。
5. 图形演示去嵌套 NavigationStack 与多余 floatingTabClearance。
6. 启动首帧与 LaunchScreen 对齐（scale1/opacity1/systemBackground/字号）；结构化真题+模拟卷后台加载回主线程，mock 索引缓存只解析一次，heavyLoaded 标记。
7. 备份：group 白名单+filename 末段防穿越（双端 normalized + iOS downloadsDir）；canonical 双端统一字段序（localQuestions 在 settings 前）、共同字段集、score %.2f；演练交卷落盘双端（手动+超时，保留 200 条，备份自动带）。
8. 下载：iOS HTTP 状态校验、同名覆盖防护（改名 -2）、浏览器 id 改 FNV-1a 稳定 hash、记录存源 URL、下载管理页暂停/继续/重试；安卓已有状态校验并加 JSON 空包校验。
9. 匹配列表：iOS displayResults 缓存 @State（去 O(n²)）、全选/随机尊重筛选（双端）、iOS 行内题图缩略 120pt。
10. 本地搜集：取消自动全选（只勾本次导入新增）；扫描 PDF 超 6 页进度+结果明示只处理前 6 页（安卓原有超页提示）。
11. 拍照：原图只纠方向框选、裁剪后才压缩；OCR 后台队列执行。
12. 分数嵌套横杠改 VStack 中间行，宽度只覆盖分子分母（安卓原已中间行+IntrinsicSize）。
13. 搜索多词 AND、大小写不敏感、字段覆盖 note/source/grade/examType（双端）。
14. 3D：flame 降级（只锥形火焰/细杆轨迹，实体降 plastic PBR，双端）；alpha 0.9→1.0 批量三镜像；石墨/金刚石/共价晶格去离子迁移 overlay；平抛双播放统一（只留自带一套）；benchMaterial/b0Mat 粗糙度微调双端同步。
15. Dynamic Type：RichMathText 按 dynamicTypeSize 缩放，上限 1.6 倍。

## 闸门
figure missing=0；乱码硬项 0；公式硬项 0；内置向量库 119 三镜像一致；download_audit 无无路径条目；launch logo OK。

## 未做/如实说明
- 物理薄模型补件未新增（本轮只做材质/overlay 低风险项）。
- 安卓匹配行内题图缩略未加（QuestionCard 内已有题图，列表行未加小图防性能问题）；iOS 已加。
- 安卓拍照原图框选未改（iOS 已改）；安卓 OCR 原走协程后台。
- 含本机题的旧备份（v9 canonical）checksum 口径已统一，旧文件导入可能校验失败，需用 v10 重新导出；不含本机题的旧备份不受影响。
- 演练记录为交卷时客观分，主观自评不回写。
- IPA 未签名（SideStore 自签），APK debug 签名。
