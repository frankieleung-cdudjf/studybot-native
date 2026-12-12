# 拍照解题 +40 用例清单（v9.86 复核线，PS-V986-01..40）

- 文件：`PhotoSolveProtocolV986Test.kt`（40 个 `@Test`），合入目标路径
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV986Test.kt`。
- 基线：origin/main `a830f86`（v9.85 合入）拍照用例 **2603**（本线实数：
  75 个 `PhotoSolve*.kt` 测试文件 `@Test` 合计 2603）；合入后预期
  2603 + 40 = **2643**。
- 纪律：只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test`、`QUJD`），不用真实
  Key、不联网、不付费。
- 验证（如实）：仓外以 kotlinc + JUnit 编译**真实** `PhotoSolveProtocol.kt`
  （快照取自 origin/main a830f86）+ 本测试文件运行，**OK (40 tests)**，0 失败。
  这只证新 40 例与当前协议层一致；合入线仍须仓内全量运行（预期 2643）
  才算全量无回归；真机 + 真实 Key 仍待最终版点验，非真机结论。

| 编号 | 覆盖点 |
|---|---|
| 01 | 哨兵/超时/图片尺寸常量 + mock 响应学科字段 |
| 02 | defaultModel 精确匹配（带空格/英文名回落 DeepSeek） |
| 03–04 | endpointUrl 豆包/DeepSeek/空/未知 |
| 05 | DeepSeek 纯文本不带图 + temperature/max_tokens/stream 参数 |
| 06 | 豆包带图 data URL + system/user 角色 |
| 07–08 | 豆包空图/无图退化纯文字、不拼空 base64、无 OCR 不带题干段 |
| 09 | systemPrompt 七字段 + 只输出一个 JSON |
| 10–12 | extractModelContent 正常/空白/缺 choices/非法/空串 |
| 13–14 | extractJsonObject 跳过前言花括号/无 JSON/未闭合/空串 |
| 15–17 | isTruncatedJson 截断/平衡非法/尾随花括号/纯文本/完整/前导空格 |
| 18–19 | parseResult 七段齐全/缺段清单（分析在、余四段缺） |
| 20–21 | 纯文本兜底（含缺段提示）/空结果（空串/空白/`{}`） |
| 22–24 | steps 与 score_points 字符串形态/未知字段/非字符串字段与数组元素过滤 |
| 25–30 | HTTP 401/402/429/404 双路/500 保留状态码与服务端信息/502 非 JSON 体/503/400 空白 message |
| 31–32 | 无 Key/OCR 空（含重拍提示）/网络/超时/异常响应文案 |
| 33–34 | IOException 分类（中断/SocketTimeout 子类/超时字样大小写/其他/空消息） |
| 35–38 | mockResult 结论数值、分学科结论（5 m/s²、2.24 L、3/4、is）、未知学科回落、分题型七段齐全与结论 |
| 39 | **二面角钝角锁定一**：法向量只用数量积列方程组，cosθ=-√15/5、sinθ=√10/5、**tanθ=-√6/3**，断言负号保留、无补角 39.23 |
| 40 | **二面角钝角锁定二**：sinθ=√10/5 且钝角取负根 cosθ=-√15/5、**tanθ=-√6/3**，全文无超纲字样 |

二面角复算：cos²θ=3/5、sin²θ=2/5，tanθ=sinθ/cosθ=-√(2/3)=-√6/3≈-0.8165，
θ≈140.77°（钝角），补角约 39.23° 不得冒充。
