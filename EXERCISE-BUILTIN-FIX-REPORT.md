# 习题页内置题库 0 道修复

根因：vector-bank.json 119 道中 3 道（PHY-11-0014/0015/0078）solutionFigure 为多图数组，
iOS VectorQuestion 按 String? 解码，一道类型不符整库解码失败 → 内置题库 0 道。
另 iOS 镜像陈旧（figure 26 道 vs 源 37 道）。

修复：
- VectorQuestion 容错解码：figure/solutionFigure 字符串或数组均可，数组拼接；必填只留 id/stem。
- iOS 镜像同步源文件，三镜像 md5 一致，119 道。
- 已下载题库包文件不在本地时不再死胡同：提示 + 一键重新下载。
- 闸门 scripts/check_builtin_bank.py：三镜像一致、119 道、字段形态兼容。

18 道三电荷题未动。
