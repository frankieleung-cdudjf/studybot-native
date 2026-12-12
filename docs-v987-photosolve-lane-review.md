# 拍照解题 +40 用例清单（v9.87 复核线，PS-V987-01..40）

- 文件：`PhotoSolveProtocolV987Test.kt`（40 个 `@Test`），合入目标路径
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV987Test.kt`。
- 基线：v9.86 合入树拍照用例 **2643**（本线实数：76 个 `PhotoSolve*.kt`
  测试文件 `@Test` 合计 2643）；合入后预期 2643 + 40 = **2683**。
- 纪律：只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test-987`、`QUJD`），不用真实
  Key、不联网、不付费。
- 验证（如实）：仓外以 kotlinc + JUnit 编译**真实** `PhotoSolveProtocol.kt`
  （快照取自 v9.86 合入树）+ 本测试文件运行，**OK (40 tests)**，0 失败。
  这只证新 40 例与当前协议层一致；合入线仍须仓内全量运行（预期 2683）
  才算全量无回归；真机 + 真实 Key 仍待最终版点验，非真机结论。

| 编号 | 覆盖点 |
|---|---|
| 01 | 哨兵/超时/图片尺寸常量 |
| 02 | defaultModel 回落变体（空/拼音/前导空格） |
| 03 | 双端点 https、互异、/chat/completions 结尾、无首尾空格 |
| 04 | 自定义模型名透传 + 未知服务商纯文本不带图 |
| 05 | OCR 引号/换行 JSON 转义不破坏请求结构 |
| 06 | 豆包图文顺序 image_url 在 text 之前 |
| 07–08 | 豆包纯图无 OCR / DeepSeek 空 OCR 均不带题干段 |
| 09 | systemPrompt 证明依据/不要只给答案/高考答题卡标准 |
| 10–12 | extractModelContent 取首条/畸形结构（null/缺 message/choices 非数组/顶层数组）/保留首尾空格 |
| 13–14 | extractJsonObject 代码围栏抠取/嵌套对象完整抠取 |
| 15–16 | isTruncatedJson 裸花括号/围栏开头不判/数组开头不判/嵌套完整不判 |
| 17 | parseResult 代码围栏 JSON 七段齐全 |
| 18–20 | 空白字段计缺失/默认结果七段全缺顺序/只缺结论 |
| 21–22 | pitfalls 字符串形态、score_points null、嵌套类型字段过滤 |
| 23–24 | 重复键后者胜/Unicode 转义解码 |
| 25–28 | HTTP 403 保留服务端信息/408 通用分支/数值型 message/401 豆包同文案 |
| 29 | 错误工厂文案格式（无 Key/OCR 空/网络空 detail/异常响应） |
| 30–32 | IOException 分类（Connect/UnknownHost/null message/超时大小写变体） |
| 33 | mock 数学学科方程题（x=2 或 3，与默认最值题区分） |
| 34–35 | mock 题型优先于学科/未知题型回落学科/题型带空格不匹配回落 |
| 36–38 | mock 实验数值（T=0.10 s、0.80 m/s²）/英语 neither/未知组合等于默认 |
| 39 | **二面角钝角锁定（新变体）**：cosθ=-3/5、sinθ=4/5、**tanθ=-4/3**（θ≈126.87°），断言负号保留、无补角 53.13、全程数量积无超纲字样 |
| 40 | **点面距离锁定**：法向量 n=(1,2,2) 数量积方程组、AP=(3,0,4)、d=|AP·n|/|n|=11/3，无超纲字样 |

二面角复算：cos²θ=9/25、sin²θ=16/25，tanθ=sinθ/cosθ=-4/3≈-1.3333，
θ≈126.87°（钝角），补角约 53.13° 不得冒充。点面距离复算：
AP·n=3+0+8=11，|n|=3，d=11/3≈3.6667。
