化境 ChemRealm 真 3D PBR 贴图目录（文件夹引用，整目录拷入 App Bundle 的 Textures3D/）

命名约定（材质名 name ∈ bench, brushed_steel, cast_iron, glass, rubber,
ceramic, cork, copper, zinc, teal_plastic, paper_label, wood）：
  <name>_albedo.png     基础色
  <name>_normal.png     法线
  <name>_roughness.png  粗糙度
  <name>_metalness.png  金属度
  environment_lab.png   环境光 IBL / 背景（等距柱状投影实验室环境图）

缺失任意贴图时材质自动回退纯色 + 物理参数，不崩溃。
