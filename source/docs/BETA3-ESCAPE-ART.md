# 天际逃亡：楼顶的第二层城市

按 **F9 → Enter** 从港区出发。每 256 米换一座街区；隔着楼缝能看见近楼的机房和落水管、更远的退台楼冠，以及属于不同街区的设备。所有路线选择仍由地面标线、障碍物上的箭头和提示框指引。街区门不是障碍物，不需要为它跳跃或滑铲。

- **白鹭港**：折线桁架吊机、驾驶室、爬梯、悬吊滑轮和配重。
- **霓虹站**：三角形钢塔、两只不同角度的微波天线和环形灯带。
- **赤铜厂**：双烟囱、检修平台、斜接水管与消光金属保温层。
- **云上庭**：玻璃温室、斜屋架、花槽与成排的常绿树。

## 编辑模型

在 Blender 4.3.2 中打开 `assets/beta3/escape/source/Cutwater.blend`，模型按可编辑的套件分开展示。位置只是展板布局；实际加载使用的是网格自身的局部原点，而不是展板上对象的平移。一个 Blender 单位等于一米。目录里的 `.gdignore` 是为了避免在运行或导出时要求玩家安装 Blender，勿删。

| Blender 对象 | 用途 |
|---|---|
| Switchyard | 顶板、女儿墙、雨水管、设备间、双风扇 |
| Exchanger | 水罐、通风百叶和管接头 |
| Shipwright / Apogee / Oxide / Conservatory | 四区地标 |
| Skyline | 中远景退台楼冠 |
| Threshold | 街区门、斜撑与下挂连接件 |
| Dripline | 平台下沿的排水、伸缩与护边装置 |

顶点属性 `Finish` 存储线性颜色，UV 的第一分量存储发光系数。游戏里的铜锈和颗粒由 `game/escape/beta3_cutwater.gdshader` 采样工程内原有的混凝土纹理。修改完手工模型后，保留对象名称、顶点色、UV、法线和 Y 向上选项，导出为 `assets/beta3/escape/Cutwater.glb`。Godot 重新导入 GLB 即可。

如需从建模源码重建，在工程根目录运行下方命令。**这会重写**这两份模型文件，手工修改过的版本请先另存。

```sh
blender -b --factory-startup -t 2 --python assets/beta3/escape/source/forge.py
godot --headless --editor --import
godot --headless --fixed-fps 60 --script res://tests/beta3_escape_art.gd
```

## 运行预算与验收

九个模板总计 7,800 个三角形，这是模板自身的面数，并非屏幕每帧的三角形数。每格复用五组 MultiMesh 和一扇街区门，12 格共用一份材质。填充新路段时只更新实例矩阵、数量和对应的街区网格引用；不为模型创建碰撞，也没有逐帧的装饰脚本。低配模式缩短远处设备的绘制距离，停用磨损纹理采样及街区门投影。

`tests/beta3_escape_art.gd` 通过 F9 和 Enter 进入游戏，再暂停进行 512 次路段结构检查，核对平台、固定池及导入的模型。原生图形驱动下还检查下挂护边和建筑包围盒。可附加 `-- --art-gallery=/绝对路径` 保存精细、实验性夜雨光照、低配对照截图。夜雨为材质诊断，不是新增的逃亡天气选项。是否能跑通各类路线应另用 `tests/escape_drive.gd` 实际过障检查。
