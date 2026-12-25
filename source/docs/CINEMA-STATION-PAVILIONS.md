# 云台车站｜两座亭不再共用一个盒子

从 F5 进入云台车站，往南广场两侧看。西站口是厚墙、低售票横洞、较高的门洞和有可见接缝的四坡顶。东候车亭用了偏脊的锌皮屋盖，近街处仍低，后段有高窗；紧邻的封闭设备间用深条形百叶、钢肋和收边，设备用途和候车正面有区别。入口为原边界的封闭门扇及真实侧返，亭内本次未开放，不把关着的门算成新路线。朝向站场仍能读原珐琅标牌和原来的检票口、候车口、客梯。

- 两座亭的 7×5 米基底和 3.60 米原踏面保留。只增加实际做了模型的两个凸形屋盖；原来的平屋边缘仍能走。西亭留至少 0.84 米的四边平带，最高 4.48 米。东亭屋面向北收缩，仅到 z21.74，南面的 3.60 米落脚区留给原电梯和运药路线。其凸屋面最高 4.77 米。
- 验证新导入模型：检查六个支撑原点与 Blender 对应网格的实际点集，逐点误差小于 4 毫米。网格或触点不能对应时不启用该差分。不改变周边建筑、旧存档、远景、时钟、导览标记或剧情逻辑。
- 北进站棚、别区均继承上一版。本轮主要修改近处建筑结构、檐边、真正的视差与屋面体块，没有新增灯或后处理滤镜。

## 来源与制作

- 西券窗、坡顶与站务房用途参考 [Historic England 的 Hexham Railway Station](https://historicengland.org.uk/listing/the-list/list-entry/1370815) 与 [Otterington Railway Station](https://historicengland.org.uk/listing/the-list/list-entry/1451045)；体块错开和棚架功能参考 [Stamford Town Railway Station](https://historicengland.org.uk/listing/the-list/list-entry/1366147)。参考的是建筑尺度和相邻房间用途，没有使用原站商标、历史照片或复制整栋模型。
- 模型在 Blender 4.3.2 中制成，继续使用上一版 [Brick Wall 001](https://polyhaven.com/a/brick_wall_001)、[Old Sandstone 02](https://polyhaven.com/a/old_sandstone_02) 与 [Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet) 的 CC0 贴图，未复制新图片。作者分别为 Dimitrios Savva / Rob Tuytel、Dimitrios Savva、Amal Kumar，详见 [CC0 许可](https://polyhaven.com/license) 和旧车站素材记录。

## 开发者重建

在包含 project.godot 的完整目录运行。覆盖原生成文件，请先备份 Blender 源中的人工修改。
~~~sh
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station_forecourt/source/forecourt.py
godot --headless --editor --path . --import --quit
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station_rooflets.gd -- B
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station_canopies.gd -- B
~~~

模型使用 game/v7/canopy_crowns.gd 中的 ROOFS 测绘点集生成，实体先去相同点集检查再安装。运行时无 Blender 依赖。旧的路线保持同一世界坐标；新坡单测在旧平带作一次起始测试定位，之后两个方向均靠游戏输入走完。另有独立从出生点到近处两亭及站台的正常 F5 走拍。
