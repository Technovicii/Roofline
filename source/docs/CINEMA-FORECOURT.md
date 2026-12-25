# 云台车站｜广场、门厅、站台

这一轮把能够从剧情出生点一路走到的南广场、两个检票亭、候车门厅和站棚连起来。西亭的宽洞口和门扇、东亭的窄分窗与售票台不是同一栋方盒换贴图；承重石墩收住入口的浅拱，檐下铁托座与上层桁架对应。大厅南端高窗改为三排较宽的透光玻璃，受力沿弧肋落到两端，下弦拉结单独建模。原中央时钟与主要标牌保留。进入大厅后，六跨浅拱板和可见横梁延伸约 35.5 米，不用重复玻璃墙承担所有过渡。

这轮不是扩地图。机械、时钟、列车、原站台和穿过门廊的路线照旧。两个小亭的窗后有内衬、售票台、暖灯和较深的侧返；旧碰撞体是封闭亭子，不能进小亭。没有增加灯光节点、任务或新落脚点。
两块原有珐琅小牌不换文字和字体，利用保留的实体背板外移 17 厘米，避开新石压顶。

## 制作、来源与许可

两份小场景包含原创 Blender 网格和复用的原始站棚其余场景。南面主厅参考 [Historic England 的 King’s Cross 站房](https://historicengland.org.uk/listing/the-list/list-entry/1078328) 和 [Network Rail 的站史](https://www.networkrail.co.uk/who-we-are/our-history/iconic-infrastructure/the-history-of-london-kings-cross-station/) 的砖面幕墙、通透的大券窗与用途不同的侧厅；檐廊侧面参考 [Historic England 的约克车站](https://historicengland.org.uk/listing/the-list/list-entry/1256554) 中砖石墙、石脚座、铁桁架与柱的衔接。只研究建筑结构，没有把这些图像、图纸、文字或第三方整栋模型包装进工程。

运行时复用已有三组已许可照片，并未新增纹理文件：
- [Old Sandstone 02](https://polyhaven.com/a/old_sandstone_02)，Dimitrios Savva，CC0，来自钟楼样板的 1K 颜色／法线／粗糙度，实际铺展宽 1.5 米。
- [Brick Wall 001](https://polyhaven.com/a/brick_wall_001)，Dimitrios Savva / Rob Tuytel，CC0，沿用北墙改版的 1K 颜色／法线／粗糙度。
- [Weathered Planks](https://polyhaven.com/a/weathered_planks)，摄影 Dimitrios Savva、处理 Dario Barresi、CC0，沿用旧云台站场资产的漫反射与法线，详见工程的素材许可表。没有额外实拍素材复制。
- 原站台和邻近体块从原工程可编辑的 station_terminal.blend 提取；选中南面中心原批次，拆掉两个旧亭的厚墙和表面，仅保留原邻楼网格与珐琅标牌。运行容许新资源缺失或材质不合时仍显示旧批次。

## 重建和测试

从包含 project.godot 的源码根目录执行。Blender 4.3.2 和 Godot 4.5.1。重建会覆盖同名文件；如手动在 .blend 中改建，先另存。
~~~sh
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station_forecourt/source/keep_neighbours.py
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station_forecourt/source/forecourt.py
godot --headless --editor --path . --import --quit
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station_forecourt.gd -- B
~~~
测试从 F5 后按方向键选站进入真实出生点，绕广场看西亭，回到中轴从门洞进站，再跑到站棚里回转。原生窗口才用鼠标事件，无窗口只替代视角角度。截图来自原生角色相机和物理输入，用同一脚本对照；不是 Blender 视窗或 Windows 帧率测试。
