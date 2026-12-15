化境ChemX 真 3D PBR 贴图目录（文件夹引用，整目录拷入 App Bundle 的 Textures3D/）

命名约定（材质名 name ∈ bench, brushed_steel, cast_iron, glass, rubber,
ceramic, cork, copper, zinc, teal_plastic, paper_label, wood,
liquid, graphite, platinum, iron, lead_plate, agar_gel）：
  <name>_albedo.png     基础色（RGB，4096×4096）
  <name>_normal.png     法线（RGB，切线空间 OpenGL Y+）
  <name>_roughness.png  粗糙度（单通道灰度）
  <name>_metalness.png  金属度（单通道灰度；金属/半金属材质才有：
                        brushed_steel, cast_iron, copper, zinc,
                        graphite, platinum, iron, lead_plate）
  environment_lab.png   环境光 IBL / 背景（4096×2048 等距柱状暗场实验室：
                        左侧大窗主光 + 天花灯带条形高光 + 深色台面反射带）

高清说明：62 张贴图真 4096 程序化生成（非放大旧图）：fbm 多一层倍频程
补高频细节，划痕/模糊/指纹/气泡等像素级参数按 SCALE=2 缩放保持物理
尺度，法线强度同步×2。模型分段同步加密×1.5（见 Models3D，尺寸不变）。

CG 化说明：表面干净、高频噪声收敛，质感靠 roughness 对比（抛光带 vs
哑光区）与暗场 IBL 的条形高光。liquid 为可染色液体基底（波纹+微气泡，
albedo 近白供 multiply 着色）；graphite/platinum/iron/lead_plate/
agar_gel 为电化学新增材质（石墨/铂/铁电极、铅蓄电池极板、盐桥琼脂）。

缺失任意贴图时材质自动回退纯色 + 物理参数，不崩溃。
生成器：chem-app/shared/true3d-assets/generate_assets.py（固定种子可复现）。
