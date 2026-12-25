# 三声收到｜山水与空气透视

## 远处为什么有三层

三地区没有围着地图摆放同一条山脉。铃市让两重山肩夹出向阳水道，背后是积雪褪去的岩峰；旧港的港门留出低斜光路，远岬不做雪线，东岸和北岸留给船厂；云台的灰蓝雪峰衬在深色城区后面，往南的山脚稍偏紫。山脊随玩家实际位置改变视差，不是相机前的图片。坡度和地质起伏来自实测地形，建筑和林冠为 Blender 中的虚构低密度远景。无导航、碰撞或触发器。

每区远景只有两组网格，均不再参加实时投影。Faults 为曲率自适应的连续地表，下接水面；Lanterns 为低矮山坞、林冠及修复后响应的远窗。坡度、沟壑、受光可见度预存于 2048 × 256 的四通道纹理，近外岸和远雪脊按高度及距离作不同散射。精细档增加岩石细节，低配置不采样岩壁细纹和密集坡面法线，港口另隐藏山坞。仅当前区取用自身地形及坡面纹理。水面用同一高程场计算地平角、距岸距离，按导出窗位置写入侧光；这是方位近似，不是实时光追或屏幕空间反射。

| 区域 | 地表三角面 | 山坞三角面 | 地表半径（米） | 最高处约（米） |
|---|---:|---:|---:|---:|
| 铃市 | 47,871 | 10,954 | 471.97 至 1,152.57 | 353 |
| 旧港 | 47,871 | 4,906 | 472.00 至 1,152.30 | 117 |
| 云台 | 47,871 | 10,646 | 471.95 至 1,152.54 | 301 |

## 源数据与重建

### Cinema • Three Horizons / 远岭地貌

Mapzen / Terrain Tiles (AWS). United States 3DEP (formerly NED) and global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey.

本作截取美国本土三处区域的公开高程数据，在 Blender 中重组和变形，非真实地图，不可用于导航；美国地质调查局不为本作背书。参见 [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/)、[Tilezen 数据来源](https://github.com/tilezen/joerd/blob/master/docs/data-sources.md)、[许可及署名](https://github.com/tilezen/joerd/blob/master/docs/attribution.md)。原始高程瓦片、获取地址、校验与处理代码在源码包中；游戏运行时无需联网。

仅取美国本土的三组 z=11 Terrarium PNG，分别位于北喀斯喀特山、内华达山和提顿山一带。每组 2×2 瓦片，采集日 2026-12-16。瓦片为高程而非摄影图像，上游由多个数据集汇集，不推断单个像素来自哪一个测量批次。地形采用不同采样中心、角向偏移、径向压缩、局部侵蚀纹理和非等比例的高度变换。原始网址、文件名和 SHA-256 见同目录 CINEMA-TERRAIN-ASSETS.json。岩壁底色与三套环境天光沿用项目已有的 Poly Haven CC0 资产（cliff_side_diff、Wasteland Clouds、Industrial Sunset、Qwantani Dusk），详见项目原有署名。

以下是美术重建流程，不是运行游戏的前置步骤。建议在源码副本中操作。使用 Python 3、NumPy、Pillow、Blender 4.3.2 和 Godot 4.5.1。先进入 assets/cinema/terrain/source，依次运行：

```sh
python relief.py
blender -b -t 2 --factory-startup --python-exit-code 3 --python bake.py
python waterline.py
```

第一步生成局部高程缓存 .npy、法线可见度图与分区岸线；第二步写出三组可编辑 .blend 及未启用 Draco 的标准 glTF 二进制网格；第三步复核三角形面积、地表朝向、UV 跨缝宽度与半径下界，并补足水面的窗光分布。若只在 Blender 改动某个网格，可单独导出对应 GLB，再执行最后一步；如果改了山形，需要同步生成匹配的法线和岸线。源资产有 .gdignore，保留上层的 .import 文件，用 Godot 重新导入。导出程序无需带入 source、文档和测试。Blender 版本不同可能产生不同的三角化和二进制散列。

## 验证

用 Godot 4.5.1 从工程根目录导入，运行 tests/cinema_relief.gd 或 tests/cinema_relief_evidence.gd。前者保留界面，后者仅在测试中隐藏界面；均从 F5 进入剧情，角色放在实际可落脚表面，采用原有第三人称相机。图形模式下先设置 ROOFLINE_V7_OUT 为已存在的输出目录，DISTRICT 取 0、1 或 2 可单区运行。第一项脚本另支持 CINEMA_ALL=1 复查四向视野。

```sh
godot --headless --path . --script res://tests/cinema_relief.gd
godot --path . --disable-render-loop --fixed-fps 60 --script res://tests/cinema_relief_evidence.gd
```

无窗口测试仅核对行为和落点，不能代替画面复查。实景调校使用 Linux、OpenGL Compatibility、Mesa llvmpipe；未在 Windows 或 RTX 5060 / 集成显卡上验证帧率，不能据此推断显卡性能。无前向增强渲染器依赖。
