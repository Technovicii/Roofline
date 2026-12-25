# 钟楼北墙｜一条不用楼梯的检修线

## 怎么爬

从云台车站的南广场往右，沿东侧街道绕到钟楼背面。站在街上面对红砖墙，先找矮的通风柜。向东沿墙接连翻上柜顶和窄托梁。第二处空隙有 **2.17 米** 宽，提前加速，在梁头前起跳，抓住高处的检修台边沿。翻上去后转身朝墙，再抓一次原钟楼屋顶。

默认键位：W 前进，Shift 冲刺，空格起跳，靠近边沿按 E，挂稳后按空格爬升。改过键位请以 F1 为准。落空后会掉回街道，向外走几步绕开托架，再从低柜这头重新爬即可，不需要重开任务或重生。细水管、窗框和灯具不提供抓手。

## 支撑和测试

北墙只增加三处支撑，不接管角色控制器，也不移动原来的钟楼或替换旧路。以下为离地高度、东西宽度、南北深度（米）：

- 通风检修柜 RainCabinet：1.30 / 2.03 / 1.76
- 钢制托梁 RunnerBeam：3.18 / 1.80 / 1.78
- 高位检修台 AccessBay：5.27 / 3.10 / 2.08
- 原屋顶：7.05 米。

Blender 建模源与游戏共用 game/v7/station_wall.gd 中 LEDGES 的米制测绘表。运行时检查 GLB 的同名承重件。若缺失或包围盒与测量偏差超过 12 毫米，不启用这三处碰撞，避免出现隐形平台。碰撞沿用原金属脚步材质。新平台在地图中各对应一个范围。

在源码根目录运行，使用 Godot 4.5.1。重建会覆盖同名 blend 和 GLB，有手工编辑先备份。

~~~sh
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station_wall/source/clockface.py
godot --headless --editor --path . --import --quit
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station_wall.gd -- verbose
~~~

脚本从 F5、向右两次、回车进入云台车站，采用独立的临时存档、默认按键和按住冲刺模式。通过游戏输入连续走到北墙，不调用定位或重生。无窗口运行时朝向由等量角度代替鼠标输入；有窗口时使用鼠标移动事件。加上 OUT 环境变量并去掉 --headless 可保存角色正常镜头截图，截图时隐藏 HUD。

~~~sh
OUT=./clock-inspection godot --disable-render-loop --fixed-fps 60 --resolution 1280x720 --path . --script res://tests/cinema_station_wall.gd -- verbose
~~~

无窗口检验 23/23。沿街各段端点直线距离之和为 156.28 米。测试先上两层，故意从托梁走空，在 (39.42, 0.01, -43.16) 落回街面，再走回 (29.41, 0.01, -43.16)，从头重爬，最后站在原屋顶 (38.84, 7.06, -41.59)。长跳经过助跑、跳跃、挂边、翻身、落下、站稳，未调用快速旅行或重置。

## 资源来源

VentClock 13 个网格、5,626 三角形，通风柜、带折边的钢梁、托座、雨管、压花钢板、铆钉及窗格在 Blender 4.3.2 中制作。使用原工程的 NorthWorks 金属图集，以及以下 [Poly Haven CC0](https://polyhaven.com/license) 的 1K 实拍材质，每种包含漫反射、OpenGL 法线和粗糙度：

- [Brick Wall 001](https://polyhaven.com/a/brick_wall_001)，Dimitrios Savva 摄影，Rob Tuytel 处理。砖墙按站区的层高及窗格调整为每块纹理约 1.62 米。
- [Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet)，Amal Kumar。检修金属每块纹理 2 米。

### 构建指纹

SHA-256，缓存来自本次 Godot 4.5.1 导入，仅作复核，不需要手工拷贝。

~~~text
8a1b8e3601061c97872c0bdc8d3f39ed8c6e3584e68a399ab2e5ded345285362  assets/cinema/station_wall/VentClock.glb
001b0652c821eef3ace05880ed11c39c804cff02abb6cf077b518eab8f520286  assets/cinema/station_wall/VentClock.glb.import
a54f88210d70dba976d3c5d38e22def1d6812b3740546ce7bca791e833421e4d  assets/cinema/station_wall/source/VentClock.blend
1b41ce6808014ad32bf78190b2dd18c21e1554f9af60584c7d1316172d49787d  .godot/imported/VentClock.glb-cd5c2f4656254d52bbd6fd3ddd7bc03a.md5
2d670a2bb1778e620c94547152479b31b0caf52e5c0a3da24f9134574001d6c0  .godot/imported/VentClock.glb-cd5c2f4656254d52bbd6fd3ddd7bc03a.scn
~~~
