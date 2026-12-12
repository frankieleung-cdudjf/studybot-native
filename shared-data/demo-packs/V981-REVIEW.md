# StudyBot v9.81 Lane D 复核报告（仓外工作包）

- 基线：origin/main `bd09856`（v9.80 合入：690 套/10578 题，拍照解题
  2443 用例，图示 missing=0）。本线基于该树只读核查 + 仓外产出，
  **未直接 push、未发中间包、未动 18 道三电荷题、未动 v8.3、
  未用真实 Key**。结论为数据与代码文本静态核对，非真机结论。
- 背景数字更正明示：任务背景称图示 unable=1071，仓内
  `shared-data/FIGURE-AUDIT.md` 实测 **unable=1069、missing=0**
  （全库 14931 题含向量库 119，图依赖 3668，已有图 2599）；
  以仓内实测为准，差 2 待合入线对账。
- 本包产出：英语标签补丁（见 `ENGLISH-TAGS-V981.md`）、拍照解题
  40 例设计+落仓准备件（见 `PHOTOSOLVE-MOCK-CASES-V981.md`）、本报告。

## 1. 真 3D 轮换抽查 32 个（32/32 通过，返工 0）

队列承 V979 预告起点顺延（V980 为仓外必查复核，未消费队列）：
物理 `phys-newton2` 起 8、数学 `math-solid-cylinder-unfold` 起 8、
化学 `chem-pcl3` 起 6、生物 `bio-cell-structure` 起 4，必查 6 项
强制入选不占名额，合计 32、互不重复。185 个已全量深抽过，本轮为复抽。

| 学科 | 模型 | 结果 |
|---|---|---|
| 物理 | phys-newton2、phys-uniformly-acc、phys-friction、phys-momentum-theorem、phys-current、phys-lens、phys-pv、phys-ideal-gas | 通过 |
| 数学 | math-solid-cylinder-unfold、math-solid-cone-unfold、math-solid-sphere-section、math-solid-prism-hex、math-func-log-shift、math-func-tan-shift、math-func-sincos-sum、math-func-sqrt-shift | 通过 |
| 化学 | chem-pcl3、chem-c2h4、chem-c2h2、chem-benzene、chem-h2o2、chem-nh3 | 通过 |
| 化学必查 | chem-hbond（氢键）、chem-nacl（NaCl 晶格） | 通过 |
| 生物 | bio-cell-structure、bio-respiration、bio-meiosis、bio-immunity | 通过 |
| 生物必查 | bio-dna、bio-photosynthesis、bio-nerve、bio-mitosis-3d | 通过 |

下一轮起点：物理 `phys-thermo1`、数学 `math-func-hook`、
化学 `chem-co2`、生物 `bio-hormone`。

接线核查：25 个样本 shape 字面量 iOS/Android 两端在位；
mol3d 通用渲染 6 个（pcl3/c2h4/c2h2/h2o2/nh3/hbond）两端读
atoms/bonds、无 shape 字面量属设计；mitosis3d 靠场景分发。
`chem-benzene` 的 shape 名 "benzene" 与硝化反应 beaker3d 同名，
但场景分发在先（mol3d vs beaker3d），读数文案不串，记观察项。
32 个样本 steps 均为 4 条，formula/desc/point/q 非空，
参数默认值全在 [min,max] 内。

### 公式独立复算（默认参数，32/32 吻合）
- 物理：a=F/m=10/2=5 m/s²；v=v₀+at（t=3 时 8 m/s）；f=μmg=0.4×2×10=8 N；
  I=FΔt=20 N·s；I=U/R=0.6 A；凸透镜 1/v=1/10-1/30，v=15 cm；
  pV=200（等温常量）；理想气体 p=nRT/V=1×0.08206×300/22.4≈1.10 atm
  （V 默认 22.4 离 step 网格为既有观察项，延续记录）。
- 数学：圆柱侧面积 2πrh=12π≈37.70；圆锥母线 l=√13≈3.61、
  侧面积 πrl≈22.65；球截面 r=√(9-1)=2√2≈2.83；正六棱柱
  V=(3√3/2)a²h≈41.57；ln 函数 a=1,b=0,c=0 过 (e,1)；
  tan 周期 π/b=π；sin+cos 振幅 √2；√x 过 (4,2)。
- 化学（原子坐标复算）：PCl₃ 键长 2.04 Å、键角 100.0°（三角锥）；
  C₂H₄ C=C 1.34 Å、6 原子共平面；C₂H₂ C≡C 1.20 Å、直线形；
  苯 C-C 1.39 Å 全等、平面正六边形（数据键级交替为凯库勒式，
  steps 明示大 π 键/环内圆圈，渲染观察项）；H₂O₂ O-O 1.45 Å 偏斜构型；
  NH₃ 键长 1.01 Å、键角 107.0°。
- 必查六项：氢键 H···O=1.80 Å、O···O=2.76 Å、O-H=0.96 Å、
  键角 104.5°、氢键 type 0 虚线；NaCl 配位 6∶6、晶胞 Na⁺/Cl⁻ 各 4、
  a=563 pm 反算密度 2.18 g/cm³（实测 2.16）；DNA 反向平行、
  A-T 2 氢键/G-C 3 氢键、螺距 3.4 nm/10 对、直径 2 nm；
  光合 6CO₂+6H₂O=C₆H₁₂O₆+6O₂、O₂ 来自水、光反应供 ATP/NADPH；
  神经静息 -70 mV、峰值 +30 mV、Na⁺ 内流/K⁺ 外流、突触单向；
  有丝分裂中期 46 条、后期暂 92 条、子细胞各 46 条。
- 生物：有氧呼吸三阶段场所序正确；减数分裂 46→92 条染色单体→n=23；
  免疫体液（抗体）/细胞（效应 T）分工与记忆细胞正确。

### O1–O3 回归（通过）
- O1 坐标系开关：27 个真 3D 场景两端均在位（iOS/Android 场景字面量
  各 27 个一致），开关默认关（`flags.coords=false`），坐标架成组
  受开关控制；右手系不变量同 V980 复算（det=+1）。
- O2 点位字母开关：两端 `flags.letters` 与数值开关独立，按钮文案
  一致（点位字母：开/关）；Android 字母行读数按开关显隐。
- O3 bio3d：19 个 bio3d 模型 shape 两端在位，顶层统一加坐标系，
  方向语义（DNA 5′→3′、神经传导、光合电子流）不随开关改变；
  本轮生物 4 + 必查 bio3d 3 个 shape 两端在位。
- 全量审计：batch1–7 = 13/10/35/31/28/50/18 合计 185
  （math 69/chem 50/physics 47/bio 19），id 0 重复；
  三镜像 JSON：shared-data 与 iOS 同 912、与 Android 同 913，
  0 不一致（仅 shared 独有 11/10 个为报告类文件）。

## 2. 语文 / 地理 live 残留 0 核查（通过）

- 全库结构化 14812 题分科：英语 4826 / 物理 3462 / 数学 2365 /
  化学 2102 / 生物 2057，**语文 0、地理 0**；三镜像数据 JSON 扫
  `"subject":"语文"`、`"subject":"地理"` 均 0 命中。
- papers-index 1092 条（物理 378/英语 193/数学 187/化学 177/生物 157）
  无语文/地理；mock 索引 690 套 perSubject 仅五科；
  formulas 140 条仅 math/physics/chem；question-manifest 无语文/地理条目。
- 地理保留项在位：review-catalog 地理 **64 模块**（id 801–864，
  全库 463 模块）；**309 考点** points 合计 309，
  review-lessons 地理键 309 条五段式 conclusion/steps/example/
  pitfall/figureSvg **309/309 齐全**（全库 2503 条）；
  demo-geo **16 个 2D 图**在位（geo-atmos-circulation 等，
  真 3D 185 个中无地理）。

## 3. 未做 / 待合入
1. 英语补丁应用与三镜像同步（dry-run 已过，合入线 --write 后 diff 核查）。
2. 拍照 40 例落仓运行逐例报告（本线未运行）；真机 OCR/UI 点验。
3. unable 1069 与背景 1071 差 2 对账；苯环键级渲染与理想气体
   默认值离网格为延续观察项，非返工。
4. 未编译 App、无真机验证，不声称已验过；未发中间包。
