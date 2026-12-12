# 拍照解题 +40 用例清单（v9.84 Lane D，PS-V984-01..40）

- 文件：`PhotoSolveProtocolV984Test.kt`（40 个 `@Test`），合入后预期
  2523 + 40 = **2563**。
- 纪律：只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test`、`QUJD`），不用真实
  Key、不联网。
- 验证（如实）：未编译仓库代码；自写 stub（`harness/StubProtocol.kt`，按
  纯文本核对的 API 签名/文案新写）+ kotlinc/JUnit harness 运行本测试文件
  **OK (40 tests)**，仅证测试文件语法与断言逻辑自洽。合入线须仓内全量
  运行（预期 2563）后才算协议层通过；真机+真实 Key 仍待最终版点验。

| 编号 | 覆盖点 |
|---|---|
| 01 | 哨兵/超时/图片尺寸常量 |
| 02 | defaultModel 豆包/DeepSeek/未知 |
| 03–04 | endpointUrl 豆包/DeepSeek/空 |
| 05 | DeepSeek 请求纯文本、不带图 |
| 06 | 豆包带图 data URL |
| 07–08 | 豆包空图/无图退化纯文字、不拼空 base64 |
| 09 | systemPrompt 七字段齐全 |
| 10–12 | extractModelContent 正常/空白/非法 |
| 13–14 | extractJsonObject 跳过前言花括号/无 JSON |
| 15–17 | isTruncatedJson 截断/平衡非法/纯文本 |
| 18–19 | parseResult 七段齐全/缺段清单 |
| 20–21 | 纯文本兜底/空结果 |
| 22–24 | steps 字符串形态/未知字段/非字符串字段 |
| 25–30 | HTTP 401/402/429/404 双路/500 保留状态码/503 |
| 31–32 | 无 Key/OCR 空/网络/超时/异常响应文案 |
| 33–34 | IOException 分类（中断/超时字样/其他/空消息） |
| 35–38 | mockResult 与分学科/分题型模拟七段齐全 |
| 39 | **二面角钝角锁定一**：cosθ=-√15/5、sinθ=√10/5、**tanθ=-√6/3**，断言负号保留、无补角 39.23 |
| 40 | **二面角钝角锁定二**：sinθ=√10/5 且钝角取负根 cosθ=-√15/5、**tanθ=-√6/3**，全文无超纲字样（法向量只用数量积列方程组） |

二面角复算：cos²θ=3/5、sin²θ=2/5，tanθ=sinθ/cosθ=-√(2/3)=-√6/3≈-0.816，
θ≈140.77°（钝角），补角约 39.23° 不得冒充。

## 合入运行结果（2026-12-12，Victoria blanket授权同意后落仓运行）

- 新类 PhotoSolveProtocolV984Test 落仓 android 单测目录；全量拍照解题测试
  kotlinc harness 编译真实 PhotoSolveProtocol 运行：OK (2563 tests)，
  0 失败（2523 基线 + 新增 40，无回归）。只用 TEST-MOCK，未用真实 Key。
  真机 + 真实 Key 仍待最终版点验。
