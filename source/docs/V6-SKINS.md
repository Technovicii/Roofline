# 风行者衣柜 · 林渡

在主菜单点击「衣柜 · 更换外观」或按 **F7**。四件外观直接可选，不用收集或解锁。选择只影响外观，速度、碰撞胶囊、动作判定和手脚接触点由同一个运动系统负责。

- **A / D** 或方向键切换外观；也可以直接点击左侧列表。
- **1 / 2 / 3 / 4** 分别查看全身、背面、面部、护腕。按住鼠标左键拖动模型旋转，滚轮缩放，**R** 复位。
- **空格** 切换站立与试跑。试跑用的是游戏内的跑步动作，预览不会挪动关卡中的角色。
- **Enter** 确认并回主菜单；**Esc / F7** 放弃预览。选择保存在 Godot 用户目录的 `roofline-v6-outfit.cfg` 内，不改关卡进度。
- 第三章进入六年前的校园回忆时自动换为少年林渡，离开回忆后恢复所选外观。少年造型不在普通衣柜中，也不会写入皮肤存档。

## 四套可选外观和一套剧情造型

| 名称 | 设计 | 模型文件 | 三角形 |
| --- | --- | --- | ---: |
| 渡风 | 22 岁林渡。旧邮包带有缝线、信纸、燕形标记和水壶。双尾围巾随速度扬起，左手是姐姐留下的铜制缓冲护腕。 | `ferry.glb` | 62,368 |
| 炉边 | 红针织帽、抬起的护目镜、卷袖、交叉皮带、独立工具卷和护膝。 | `foundry.glb` | 58,756 |
| 白岭 | 白色防风兜帽、绒边、睡袋、外置绳圈、雪套和高帮鞋。 | `summit.glb` | 64,304 |
| 棱镜 | 保留 Beta 3 的 KITE 07 封闭面罩、橙色防水包和腕表。 | `KITE07.glb` | 17,840 |
| 校园记忆 | 16 岁林渡，蓝白校服、校徽和运动鞋。此时没有成年后的机械护腕，也没有背邮包。 | `school.glb` | 44,130 |

## 材质、动画和装备

新造型用 Blender 的 Python 接口生成三维网格，附有可以用 Blender 直接打开、逐件编辑的工程。游戏加载导出的 GLB，**不是**启动时用基本体拼人，也不要求玩家安装 Blender。五套角色均按相同的 17 个运动枢轴建模。它们是分件铰接的模型，不是带权重蒙皮的整张人形网格。

- 编辑器中的 `Pelvis`、`Spine`、`Neck`、背包与织带、成对的肩/肘/腕以及髋/膝/踝与游戏求解器一一对应。换装只替换网格，保留活动关节、玩家相机和插值节点。
- 每个角色模型的局部明暗用 Blender 中的短距射线写入顶点色。材质名开头的编号用于区分发束、眼睑、护腕、纤维与皮革等表面。载入后按枢轴合并为 17 个不透明表面，第一人称只显示双臂和双手的四个表面。关节、眨眼、发梢、指节、背带和围巾由游戏驱动，静态 Blender 工程里不包含这些运行时动作。
- 剧情中 **G** 使用护腕牵引，**空中下落时按住跳跃键** 展开「昼燕」滑翔翼（若改过键位，以游戏设置为准）。`cable.glb` 是约 1 米的基准缆绳，沿局部 −Z 轴伸长；`wings.glb` 包括背部挂架和两片分别展开的机翼。左臂朝向目标、滑翔时上身前倾及双腿收展都属于表现层，实际牵引与滑翔由剧情规则控制。

## 模型源文件

- 新模型：`assets/v6/skins/`，对应的六个 `.blend` 与建模脚本在其 `source/` 内。`.gdignore` 使 Godot 不会直接导入 Blender 原件。
- 旧版棱镜：`assets/beta3/runner/KITE07.glb` 和 `assets/beta3/runner/source/KITE07_Tideglass.blend`。
- 逻辑：`game/runner.gd`、`game/v6_wardrobe.gd`、`game/v6_lindu.gdshader`、`game/v6_wings.gd`。

通常直接修改 `.blend` 再导出 GLB 即可；确保保留原物体名、铰接原点、材质编号、UV 和顶点色。如果希望从脚本重新生成，在项目副本的根目录用 Blender 4.3.2 运行以下命令。**这些命令会覆盖对应的 .blend 和 .glb，请先备份手工修改。**

```text
blender -b --factory-startup --python assets/v6/skins/source/windcarved.py -- ferry
blender -b --factory-startup --python assets/v6/skins/source/windcarved.py -- foundry
blender -b --factory-startup --python assets/v6/skins/source/windcarved.py -- summit
blender -b --factory-startup --python assets/v6/skins/source/windcarved.py -- school
blender -b --factory-startup --python assets/v6/skins/source/flight.py -- wings
blender -b --factory-startup --python assets/v6/skins/source/flight.py -- cable
```

## 检查方式

测试应在隔离的用户目录执行。使用 Godot 4.5.1 打开项目并导入资源后，从项目根目录执行：

```text
godot --headless --path . --fixed-fps 60 --script tests/v6_skin.gd
godot --headless --path . --fixed-fps 60 --script tests/v6_skin_contact.gd -- ferry
godot --headless --path . --fixed-fps 60 --script tests/v6_skin_wings.gd
```

第二条末尾可以换为 `foundry`、`summit` 或 `school`。以上检查覆盖衣柜键鼠操作和外观保存、各角色 GLB 索引数量、第一/第三人称切换、鞋底与挂边、滑翔姿态、出索方向和回忆切换。原生图像检查入口为 `tests/v6_skin_capture.gd`；启用图形渲染器后可在 `--` 后指定输出目录及 `--publish`。检查用的近景会切换独立相机，剧情画面在隔离存档中直接定位到第三章，未更改玩家正式进度。
