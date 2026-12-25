# 云台车站｜拱廊、列车和山城

进剧情选择云台车站。站在南广场向里看，正中的玫瑰窗、黄铜表盘和高处的旧塔在同一条视线上。绕过行李堆，可以在玻璃拱顶下的站棚上跑。往北上高架，山腰的铁路会在屋顶之间连续显露。车站近处的列车仍按原来的调度运行。拱廊上的 21:42 是纪念时刻，不是任务钟，也不报实时火车时刻。

## 哪些能走

- 大厅横跨 49 米，沿站台方向分为六跨，共 38.4 米。独立设有七组拱肋、透光扇窗和悬挂灯。主厅模型不带碰撞、相机、导航、任务、触发器或独立动画。
- 站棚、行李堆、邮包货台、桥面和车厢的 16 处原落脚面，补入分缝、止滑板、压边、锁扣及承重件。它们依据原测绘边界制作，不增高原碰撞。装饰最高处与原踏面相差不超过 4 厘米。
- 车站范围之外的 342 个山城地块是背景，不是新增可达建筑。地块与山体按方位各并成 16 组，并非每幢一个绘制对象。旅馆、厂房、水塔和斜顶住宅共用山体高度曲线；前后两段共 30 跨铁路高架为远景结构。
- 北墙有一条新增的检修攀登线，单独加载，详见 [钟楼北墙](CINEMA-STATION-WALL.md)。不要把远景铁路当成可跳落点。

## 资源与渲染边界

主数据是 Blender 4.3.2 中建模并导出的 ChimingHall（113 个网格，159,662 三角形）。文件内保留了法线、UV 和顶点色；Godot 导入时生成切线。运行时按网格分配材质，玻璃、暖光窗格、山岩分开处理。可编辑源的相对贴图路径指向原工程 assets/v7/station/ 的四张 1024 像素 NorthWorks 贴图：Pigment、NormalGL、ORM、Afterglow。山岩使用原有 [Cliff Side](https://polyhaven.com/a/cliff_side) 的漫反射通道，Dario Barresi、James Ray Cock 摄影，Jenelle van Heerden 处理，Poly Haven CC0，详见 assets/materials/RIFT_CREDITS.md。

湿石倒影是随视线变化的局部近似，受表面、距离和粗糙度调制，并非实时光追或完整镜面反射。屋顶玻璃是兼容渲染下的半透明材质。远处的细分件与植被按画质和距离裁剪。这里的图形检查来自 Linux OpenGL 软件渲染，不是 Windows 或某款显卡的帧率测试。

## 重建与复验

日常修改可直接打开 assets/cinema/station/source/ChimingHall.blend。完整重建会覆盖同名源文件和 GLB，手工修改请先另存。以下命令在包含 project.godot 的完整源码目录中运行，保留原有 assets/v7 与 assets/v64。

~~~sh
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station/source/atrium.py
godot --headless --editor --path . --import --quit
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station.gd
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station_contacts.gd
godot --headless --fixed-fps 60 --path . --script res://tests/v64_station_walk.gd
~~~

atrium.py 依次载入 terrace.py、hillside.py、rise.py、gallery.py，复用原车站 works.py 的建模工具。实际运行入口为 game/v7/station.gd → game/v7/chiming_hall.gd；雨地反射位于 game/openstory/vista/rainline.gdshader。模型不依赖运行时 Blender。

定位抽样与连续通关是两类独立测试。cinema_station_contacts.gd 将角色分别放到 16 处原位置，触发跳落与滑铲，并检查支撑、位置与动作。首版原生窗口共存了 32 个实机采样，52/52 项通过。v64_station_walk.gd 复跑 36 段旧路线，累计 4,125.1 米，365/365 项通过。新增北墙从出生点开始，不使用定位抽样。

### 构建指纹

以下为此批原始文件及 Godot 4.5.1 核验缓存的 SHA-256。缓存不需要随源代码分发，重导入后可能因引擎、导入设置或生成顺序而变化。

~~~text
0543f0ddb369355e7a4ea76a6bcdc94d8f118ac31f3067d49abd43b916d3e486  assets/cinema/station/ChimingHall.glb
5476f51dd8b9119e875e5be8211bcb40e93ee12d6254a2e8631630d9bf1da948  assets/cinema/station/ChimingHall.glb.import
55b9cdb67e19b09382e803affc8ff28ee53d2a3643d7d4519d4f0ea8534eff35  assets/cinema/station/source/ChimingHall.blend
517aec62d7cd3c3becb8de374ab340144b33f6671fd8c07f0aa3a436a77f390e  .godot/imported/ChimingHall.glb-be3491b32800f35e965931a05c2fc686.md5
735113fd774b48ae81b6d4821c78e55f37310469c07623ea28de00986b0c6927  .godot/imported/ChimingHall.glb-be3491b32800f35e965931a05c2fc686.scn
~~~
