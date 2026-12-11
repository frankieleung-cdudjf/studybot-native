# StudyBot v9.3 Lane A 报告：数学真题图片 OCR 入库

- 分支：`v93-math-ocr`（自 main `31bb078` 建出）
- 日期：2026-12-11
- 本批新增：**11 套 / 233 题**（演练库数学卷由 14 套/442 题增至 25 套/675 题）
- 校验：`/tmp/mathocr/validate_math.py` 对 11 个新增 JSON 全量校验——题号连续唯一、分值和=150（甲/乙卷按考试计分只计一道选考题）、选项/答案格式合法，**0 错误**。

## 一、加工方法（图片 OCR + 复核）

1. **来源**：本地已持有的试卷/答案 PDF（`app/papers/<年份>/`，与 GitHub raw 同源，见下表），**渲染成图片后识别**，不直接用 `pdftotext` 拆数学公式（文本层分数、上下标、根号会打碎）。
2. **渲染**：`pdftoppm -png -r 200` 逐页成图。
3. **OCR**：RapidOCR（`rapidocr-onnxruntime` 1.4.4，pip 安装）逐页识别，产出 `ocr.txt`。
4. **人工复核（逐题）**：把每页 PNG 逐页看图核对——数字、符号、上下标、分式、选项字母、表格数字、图形（直方图、坐标图、立体图）全部与原图一致才入库；公式按原文重组为 LaTeX（`$...$`）。
5. **答案核验**：10 套有本地官方答案 PDF 的卷，与官方答案逐题核对关键数字；1 套无官方答案 PDF 的卷（2022 新高考II卷）全部据题重算（选择题逐项验算、多选题逐项判定、填空题代入验算、解答题按官方思路完整推导，另用 Python 穷举/坐标/数值扫描复核关键结论）。
6. **复核通过率**：233/233 题通过，**100%**。复核中发现并纠正的错误见各卷 `answerNote`（如 2022-I Q16 周长 13 非 12、Q19(1) 距离 √2 非 3√2；2022-II Q11 答案 CD 由坐标体积重算确认；2023 甲文 Q1 封面“1.B”有误、Q18(2) 高为 1 非 A1C 长度；2024-I Q1 集合为立方 $x^3$ 非平方；2026-I Q11 圆心 $(0,\sqrt3)$ 的根号在文本层丢失）。

## 二、本批套卷清单（来源平台与 URL）

| 套卷 | 题数 | 客观/主观 | 答案来源 | 试卷来源（公开链接） |
|---|---|---|---|---|
| 2026 新高考I卷数学 | 19 | 14/5 | 官方参考答案及评分建议 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2026/2026年新高考I卷数学试卷.pdf |
| 2024 新高考I卷数学 | 19 | 14/5 | 官方答案解析 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2024/2024年新高考I卷数学试卷.pdf |
| 2024 新高考II卷数学 | 19 | 14/5 | 官方答案解析 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2024/2024年新高考II卷数学试卷.pdf |
| 2022 新高考I卷数学 | 22 | 16/6 | 官方答案解析（图片型 PDF，OCR 后看图复核；Q21 另以两家公开解析交叉核对） | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2022/2022年新高考I卷数学试卷.pdf |
| 2022 新高考II卷数学 | 22 | 16/6 | **无官方答案 PDF，全部据题重算核验** | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2022/2022年新高考II卷数学试卷.pdf |
| 2024 北京数学 | 21 | 15/6 | 官方答案解析 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2024/2024年北京卷数学试卷.pdf |
| 2024 天津数学 | 20 | 15/5 | 官方答案解析 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2024/2024年天津卷数学试卷.pdf |
| 2022 浙江数学 | 22 | 17/5 | 官方参考答案 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2022/2022年浙江卷数学试卷.pdf |
| 2022 全国乙卷理科数学 | 23 | 16/7 | 官方参考答案 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2022/2022年全国乙卷理科数学试卷.pdf |
| 2022 全国甲卷理科数学 | 23 | 16/7 | 官方参考答案 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2022/2022年全国甲卷理科数学试卷.pdf |
| 2023 全国甲卷文科数学 | 23 | 16/7 | 官方参考答案 | https://raw.githubusercontent.com/frankieleung-cdudjf/tifen-review-app/main/papers/2023/2023年全国甲卷文科数学试卷.pdf |

注：甲/乙卷 23 题含两道选考题（Q22/Q23），考试计分只计一道，文件保留两道；`index-additions-math.json` 中客观/主观按文件内题数计（16/7，合计 23）。

每套的 `answerNote` 字段已注明“图片 OCR + 复核”来源，与 PDF 文本层来源分开标注。

## 三、排除清单

- **无排除题目**：本批 11 套 233 题全部通过复核入库，无因图片质量差而排除的题目。
- **注意事项（已按复核结果入库，非排除）**：
  - 2022 新高考II卷 Q6：原卷 A、C 两项在印制件中文字相同（均为 $\tan(\alpha-\beta)=-1$），按官方答案选 A，分析中已注明。
  - 2022 新高考II卷 Q19：直方图各组频率/组距按原图读取（0.001/0.002/0.012/0.017/0.023/0.020/0.012/0.006/0.002），平均年龄 44.65、区间概率 0.84、贝叶斯概率 0.0014 均据此算出。

## 四、不可达平台清单（未绕过任何登录/付费墙）

本线原计划扩大到小红书、抖音等公开平台的图片版试卷，实际搜索结果：

- **小红书 / 抖音**：公开搜索未发现可直接查看原图的试卷帖（无直链图片）；平台大多需登录才能看全文/原图，**未绕过**，本批未从这两个平台取材。
- **文库平台（付费/积分/会员墙，未绕过）**：
  - https://www.doc985.com/doc/90832.html
  - https://www.doc985.com/doc/222367.html
  - https://www.doc985.com/doc/184729.html
  - https://www.doc985.com/doc/71911.html
  - https://www.doc985.com/doc/331291.html
  - https://max.book118.com/try_down/248074113034006043.pdf（试读/付费墙）
  - https://gsimg.gengsan.com/ziyuan/wenjian/tupian/2024/06/1717809256999882.pdf（文字版 PDF，公式已剥离，不可用作图片源）
  - https://download.s21i.co99.net/23114602/0/1/ABUIABA9GAAgjNbftgYonpT4pAc.pdf?f=2024年高考数学试题.pdf&v=1725426444
- **结论**：本批实际可用的图片源是本地已持有的试卷/答案 PDF 渲染成的图片（与 GitHub raw 同源，上表已列）。小红书/抖音图片帖若后续由总协调或用户直接提供可直看的帖子链接，可再补。

## 五、剩余数学缺口

- **2023 全国甲卷理科数学**：本地无试卷 PDF，GitHub raw 也无该卷，未入库（PENDING.md 批次里的甲卷数学即指此卷；已入库的是 2023 甲卷**文科**）。
- **2023 新高考I卷 / 2023 新高考II卷 / 2025 新高考I卷数学**：本地只有试卷 PDF，无官方答案 PDF；需像 2022 新高考II卷一样全部据题重算，本线时间有限未做。
- **其余 PENDING.md 数学卷**：2017–2021 年各卷、2025 年其他卷等，按 PENDING.md 顺序待后续批次。
- **工具**：本机无 tesseract（`apt-get install tesseract-ocr` 失败：apt 锁被占用且包不可定位，未再硬试）；RapidOCR 可用，数学公式靠人工看图复核补足（公式识别非全自动）。

## 六、新增文件清单

- `2024-newgaokao1-math.json`、`2024-newgaokao2-math.json`、`2022-newgaokao1-math.json`、`2026-newgaokao1-math.json`、`2024-beijing-math.json`、`2024-tianjin-math.json`、`2022-zhejiang-math.json`、`2022-yi-science-math.json`、`2022-jia-science-math.json`、`2023-jia-math-wen.json`、`2022-newgaokao2-math.json`
- `index-additions-math.json`（本批 11 套的 index 条目，供总协调合并进 `index.json`）
- `OCR-MATH-REPORT.md`（本文件）
