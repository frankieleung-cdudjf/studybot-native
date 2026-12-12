# 拍照解题模拟用例清单（v9.83 新增 40 例，PS-V983-01..40）

- 基线 v9.82 `317399b`：拍照解题 2483 用例。本批 +40，合入后 2523。
- 落仓准备件：`PhotoSolveProtocolV983Test.kt`（40 个 `@Test`，与本清单一一对应），
  合入线放入 `android/app/src/test/java/com/tifen/review/data/`。
- **不用真实 Key**：只用模拟哨兵 `TEST-MOCK` 与虚构占位 `sk-mock-983`，不联网。
- 运行状态（如实）：本线克隆结果触发执行风险提示，未编译/运行仓库内代码；
  改用自写 stub（按纯文本读到的协议 API 签名与文案复刻，`harness/StubProtocol.kt`）
  + kotlinc/JUnit harness 运行本测试文件：**OK (40 tests)**。这只验证测试文件
  语法与断言逻辑自洽，**不构成真实协议实现通过证据**；合入线须在仓内对真实
  `PhotoSolveProtocol.kt` 全量运行（预期 2523）并报告。
- 协议 API 与错误文案已逐项对仓内 `PhotoSolveProtocol.kt` 纯文本核对
  （defaultModel/endpointUrl/mapHttpError/classifyIOException/isTruncatedJson/
  extractModelContent/missingSegments/mockResultFor 等）。

## A. 守卫与错误映射（01..08）
01 空 Key 拦截；02 豆包默认模型与双端点 URL；03 401/402/429 文案分开；
04 404 豆包提示 ep- 接入点、DeepSeek 不提示；05 500 保留状态码+服务端信息；
06 超时分类（InterruptedIOException / timed out / 普通网络错误）；
07 截断 JSON 判定（平衡/纯文本不判截断）；08 extractModelContent 正常与空/坏输入。

## B. 解析鲁棒性（09..12）
09 缺段命名（结论/得分点）；10 纯文本兜底单步；11 `{}` 为空结果；
12 豆包空图退化纯文字、有图发 image_url。

## C. 数学（13..20，含锁定）
- **13 锁定（放大构造）**：A(0,0,0)、B(2,0,0)、C(0,2,0)、P(0,-2,2√6/3)，
  二面角 C-AB-P：cosθ=-√15/5、θ≈140.77° 钝角、**tanθ=-√6/3**；
  断言负号保留、无补角 39.23、无正值。独立复算吻合。
- **14 锁定**：钝角 sinθ=√10/5 → cosθ=-√15/5（取负）→ tanθ=-√6/3。
- 15 等差 S₁₀=155；16 双曲线 e=5/3；17 二项系数 C(5,2)=10；
  18 法向量设 n=(x,y,z) 列方程组得 (1,-1,1)（只用数量积，无超纲字样）；
  19 sin75°=(√6+√2)/4；20 不等式 2<x<3。

## D. 物理（21..26）
21 斜抛最大高度 5 m；22 并联电阻 2 Ω；23 重力做功 -60 J；24 波速 10 m/s；
25 半衰期剩余 1/8；26 洛伦兹力 0.3 N。

## E. 化学（27..31）
27 H₂SO₄ 中 S 为 +6 价；28 滴定 n=0.002 mol；29 丙烷 C₃H₈；
30 合成氨减压向逆反应；31 Fe³⁺+KSCN 血红色。

## F. 生物（32..36）
32 模板 TAC→密码子 AUG；33 哈迪-温伯格 Aa=0.48；34 有氧呼吸第二阶段
线粒体基质产 CO₂；35 胰岛 B 细胞胰岛素降血糖；36 能量传递 100 kJ。

## G. 英语与模拟矩阵（37..40）
37 过去完成时 had started；38 被动 was built；39 五科 mockResultFor 七段完整；
40 哨兵 Key 在模拟响应中永不回显。

## 未覆盖（如实）
真实协议实现全量运行（待合入线）、真机 OCR、模拟标识 UI、真实模型解题能力、
iOS 编译——均待合入/真机，本清单不构成通过证据。

## 合入运行结果（2026-12-12，Victoria 23:06 明确同意后落仓运行）

- 新类 PhotoSolveProtocolV983Test 落仓 android 单测目录；全量拍照解题测试
  kotlinc harness 编译运行：OK (2523 tests)，0 失败（2483 基线 + 新增 40，
  无回归）。只用 TEST-MOCK，未用真实 Key。真机 + 真实 Key 仍待最终版点验。
