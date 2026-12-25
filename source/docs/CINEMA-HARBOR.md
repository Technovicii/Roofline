# 旧港｜远潮门与渡口拱廊

## 看哪里

在剧情模式的旧港渡口，沿灯串向北走。抬头能看见一边带时钟、另一边装卷扬机百叶的双塔，塔间分别是上部桁梁通廊和可供船舶通过的抬高桥面。往西走到瞭望台，落日落在两层桥之间。转到东侧 02 吊机，灯塔前方仍是原来的开翼航道。渡口近景的茶社窗台、挂灯、邮格、潮蚀窗框和排水沟可以直接走近；铜边止滑板在吊机上。

西岸是穹顶海关和分层账房，西北是窑炉仓群，东侧船坞由两跨拱顶、门式起重机和筒仓群组成，南侧有冷却塔与工厂。双烟囱客轮、海缆作业船和八条带曲面帆的船分别按海湾开敞程度布置。远岸和桥梁均在可玩区外，不能登上去；大型机械和船只为静态背景，不是模拟船运。角色身边的原玩法目标、渡船、吊机任务和灯塔开关仍由原剧情系统控制。

## 资源及许可

- `assets/cinema/harbor/TidalGate.glb`：本项目原创 Blender 网格，64 个集合对象、121,814 三角形。文件 SHA-256：`4144fe7851dc29ff3d59ff4c3055a69d59716287c7d64b36946c4987c0751a1c`。
- `assets/cinema/harbor/source/TidalGate.blend` 是可编辑原件，含内嵌材质。对应的 `tidal_gate.py`、`shore.py`、`packets.py`、`frontage.py`、`export_gate.py` 是 Blender 建模和导出文件。使用现有 `assets/v7/harbor/source/` 中的单位、工艺库和原始测量数据。无需第三方 Blender 插件、联网或 Draco。
- 继承本项目原制 `assets/v7/harbor/HarbourCoats_{Base,Normal,ORM}.png` 与 `TideSlab.png`；材质源为 `coat.py` 和 `tidal.py`。Godot 使用一份共享图集，不在每个 GLB 中重复封装。保留完整硬边、切线、UV 与角点色。
- `game/openstory/cinema_harbor_coats.gdshader` 用原有 [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02)（Poly Haven，CC0 1.0）控制潮染和粗糙度。在砖石外墙按物理尺度套用砖缝；玻璃基于观察方向改变窗框遮挡、反射与室内明暗，不使用屏幕纹理、不做实时室内渲染。其他共用资源见工程根目录 `THIRD_PARTY_NOTICES.md`。
- `game/openstory/v7_harbor.gd` 仅在进入旧港时装配远岸与饰面。双塔主轮廓 C8 在全部画质保留；P8、L8 按档位简化；W8、E8 是局部装饰，仅在平衡和精细档、39/54 米内可见。窗面精细着色只在平衡、精细档启用。保留原来的减少动态、旗帜和水面材质切换。

## 复建

在工程根运行下列指令。Godot 打开项目会自动导入 GLB。重新烘焙会覆盖同名资产；若手工修改过原件，请先备份。Blender 版本、浮点和导出器选项会影响散列。

```sh
blender -b --factory-startup --python-exit-code 9 --python assets/cinema/harbor/source/tidal_gate.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/cinema_harbor_clearance.gd
godot --headless --path . --fixed-fps 60 --script res://tests/cinema_harbor_clearance.gd -- eyes
godot --path . --disable-render-loop --resolution 1280x720 --fixed-fps 60 --script res://tests/cinema_harbor_views.gd -- tea fp-ticketbooth slipway oldport arrival boats glide
```

图片默认写到 `user://V7HarborViews`，可用 `V7_PROOF` 设置输出目录。由主场景启动、F5 打开章节后进入旧港，切换真实第一/第三人称。对比图在若干固定实地站位重生并隐藏 HUD，仍使用正常玩家相机和 FOV；滑翔使用真实冲刺和跳跃输入，不是航拍或 Blender 预渲染。设置 `V7_EXPECTED_GATE` 为源文件散列可额外锁定本次烘焙。单独的北堤外墙路线及全程不重生测试见外墙说明，不要把站位对照测试当作全程通关。

## 分支验证与限制

Blender 4.3.2、Linux Godot 4.5.1、X11、OpenGL Compatibility、Mesa llvmpipe。锁定上述源散列后，从 F5 载入真实游戏场景读回 64 簇、121,814 三角形。仅港口与共享新地貌的图形验证 41/41，含取景、画质、动效开关与正确资源加载；无头入口 18/18。检查 57 个远岸簇的全局包围盒均在原港区之外，7 个近景簇不包含相机或物理体。第三、第一人称原地形回归分别 94/94：每视角 48 段真实键盘动作，18,276 个采样时步、292,416 次身体和相机线段检查，未发现新增美术网格穿入采样范围。最初试过一条穿过旧路牌的直线，会被原实体阻挡；验收改用相邻空隙和贴窗段双向实走，未移走路牌。

相同 1280×720 精细档、HUD 关闭的画面计数（可见 Draw Call / 图元；包含同轮共享地貌变化，但不含后续外墙和任务）：

| 站位 | Beta | 远潮门与新地貌 |
| --- | ---: | ---: |
| 渡口出生朝北 | 620 / 556448 | 672 / 678265 |
| 瞭望台朝北 | 468 / 458614 | 500 / 553421 |
| 灯塔侧看客轮 | 142 / 124161 | 150 / 166108 |

本轮确实增加了可见图元和渲染开销，无法从单帧读回推断连续帧率或 Windows 实机流畅度。软件 OpenGL 不是 RTX 5060 或 5600U 核显测评；未验证 Windows 原生和上述显卡的帧率、显存或热降频。极低画质仅保留必要轮廓和功能，远处细索会有亚像素闪烁或消失。采样通路通过不保证任意自由角度绝对无穿帮。若仅回退这部分，应移除新资源预热条目并还原旧的 `v7_harbor.gd`，其他系统不要整体回滚；如果需要保留北堤攀爬，请保留其独立安装行。
