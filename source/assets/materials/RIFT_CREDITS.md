# 越脊 V4.2 · 潮门、赤峡、云端的材质来源

新增两组 1K 贴图均取自 Poly Haven，依照 [CC0 1.0](https://polyhaven.com/license) 使用。游戏离线读取本地资源，不会在运行时访问素材站。下列文件为原站 JPG，未改动；右列为原始 MD5。

| 文件 | MD5 |
| --- | --- |
| cliff_side_diff.jpg | a64986e5f858e4f8df30f0394ededd78 |
| cliff_side_nor_gl.jpg | 604fd4101fe5ad92181c22b96ed795c5 |
| weathered_planks_diff.jpg | 5d7c9e7088bfa54490ba03ba15b660d8 |
| weathered_planks_nor_gl.jpg | 119541f6b143f21f0a6e9774e9208905 |

- [Cliff Side](https://polyhaven.com/a/cliff_side) · 摄影：Dario Barresi、James Ray Cock；处理：Jenelle van Heerden。用于赤峡沉积岩、冰脊山体，另以单通道控制金属风化和水流明暗。
- [Weathered Planks](https://polyhaven.com/a/weathered_planks) · 摄影：Dimitrios Savva；处理：Dario Barresi。用于断桥枕木。

导入时使用 Godot 的 3D 显存压缩与多级纹理过滤。表现层还复用了原版已有的 Concrete Floor 02 材质。核显优先模式不启用本次追加的地表明暗、配件和水流网格。
