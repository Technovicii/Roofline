# 越脊 / ROOFLINE · V7 Cinema

Godot 4.5.1 制作的离线跑酷游戏。V7 Cinema 重制铃市、旧港和云台站的关键街段、建筑与可攀爬空间。F5 进入剧情，现场任务需要完成操作并确认才会结算。

## 从源码运行

1. 使用 Godot 4.5.1 打开 [source/project.godot](source/project.godot)，等待资源导入。
2. 运行主场景。Windows 导出需要匹配版本的 Godot 导出模板，配置见 [export_presets.cfg](source/export_presets.cfg)。
3. Blender 可编辑原件与游戏使用的 GLB 位于 source/assets 下。V7 设计与验收说明位于 source/docs。

## 操作

| 按键 | 功能 |
| --- | --- |
| F5 | 进入剧情 |
| WASD / Shift / Space | 移动 / 跑走切换 / 跳跃 |
| E / V | 抓攀或交互 / 切换视角 |
| Tab / F4 | 街区手记 / 画质设置 |
| F7 / F9 / F10 | 衣柜 / 天际逃亡 / 高空急件 |

## V7 Cinema 更新

- 铃市西岸丝栈、旧港北堤与云台站亭增加近场建筑细节和连通空间，保留原路线与抓攀点。
- 剧情交接点增加核册、装配、分水、配线和风铃操作。正确完成并确认后才写入进度。
- 正式版使用独立存档目录，首次启动从空进度开始。旧版存档保留。
- 场景、操作和验证范围见 [Cinema 验收](source/docs/CINEMA-VALIDATION.md)、[存档隔离](source/docs/CINEMA-SAVE-ISOLATION.md)与 [V7 更新记录](source/docs/V7-CHANGELOG.md)。

## Windows 运行包

本仓库保存源码和素材。Windows 独立版需使用 Godot 导出，或从 [V7 Cinema Release](https://github.com/Technovicii/Roofline/releases/tag/v7.0) 下载独立版。EXE 未签名。源码仓库不包含体积较大的 EXE；请勿将其直接提交到 Git。Windows 真机性能仍需在目标设备验证。

素材和引擎许可见 [第三方声明](THIRD_PARTY_NOTICES.md)和 [Godot 许可](GODOT-LICENSE.txt)。
