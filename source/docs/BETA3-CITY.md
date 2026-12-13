# 港湾工务：市区场景模型

Beta 3 在保留原版城区路线和碰撞的前提下，给原有物件换上了 Blender 制作的模型。不是用截图作背景，也不是给整座城替换一个色调。观景轮、索道、建筑主体和屋面仍使用原有系统；新增模型取代其中 11 类物件。

## 从哪里看

- 起点正前方能看到上部镂空的双翼楼冠，左侧是通信塔。先看低墙圆角护条、滑铲门的黄黑包脚，再靠近左侧蹬墙看面板和灯具。
- 过第一座桥后，右手边有一台白色屋顶冷凝机，登上去能看到网罩内的七片扇叶、回水铜管和检修扣。
- 在货港、西山、北岸等街区，留意箱体压筋、右端门锁杆、水塔外圈和机房的侧梯。F6 切到雨天，看金属上表面的潮湿反光。

| 类别 | 城区内放置数 |
|---|---:|
| 冷凝机 | 249 |
| 机房 | 156 |
| 货柜 | 91 |
| 水塔 | 66 |
| 蹬墙板、撑跃矮墙、滑铲门 | 31、63、62 |
| 通信塔 | 3 |
| 三类高楼冠部 | 89、21、25 |
| 合计 | 856 |

数量是**同一套件的放置次数**，不是 856 个独立模型。每类使用一层常驻模型，七类另有检修细节层，合计 18 个网格。独立模型目录不参与碰撞；原城的 7,233 个碰撞形状和赛道定义不动。风机叶轮用着色器转动，不为每台机械挂逐帧脚本。

## 源文件与重建

- Blender 原件：`assets/beta3/city/source/HarborWorks.blend`，按系列分集合，原点是游戏在楼顶的安装座。摆放位置仅用于模型目录，游戏只取局部模型。
- 运行时：`assets/beta3/city/HarborWorks.glb`。美术源目录有 `.gdignore`，Godot 不需启动 Blender，Windows 玩家也不必安装它。
- 构建脚本：`assets/beta3/city/source/studio.py`。在另一份源码中运行 `blender -b --factory-startup --python-exit-code 1 --python assets/beta3/city/source/studio.py` 可重新生成 Blender 文件与 GLB。重建会覆盖该副本中对这两个文件所作的手工修改。
- 材质：网格颜色层 `Coat` 保存线性顶点色，`Finish` 的 U 坐标指定涂层或旋转件，V 携带接触压暗。Godot 用单表面着色器叠加旧城已有的混凝土颗粒及雨水场。保留颜色层、UV 层、模型名和局部原点，不要将目录位置应用为网格变换。
- 分批和视距见 `game/city_foundry.gd`。常驻网格按轮廓与区域合批，细件使用更小的近区，避免提交远处的螺栓和网罩。F8 核显档只摘除这层细节，仍保留所有 856 处模型的主体。

## 自检

在导入过的工程目录用 Godot 4.5.1 执行：

```sh
godot --headless --path . --script tests/beta3_city.gd
godot --headless --path . --script tests/city_routes_driven.gd
godot --path . --fixed-fps 60 --script tools/render_bench.gd
godot --path . --fixed-fps 60 --script tools/render_bench.gd -- --low-spec
```

渲染探针统计三处机位的绘制次数、图元工作量，不等于显示器实测帧率。需要实机对照图，可用 `godot --path . --disable-render-loop --fixed-fps 60 --script tests/beta3_city.gd -- /绝对路径/截图目录`，输出主菜单、初次进场、精简档、设备特写及天际线。特写只移动验收机位，不改变实际跑酷镜头。
