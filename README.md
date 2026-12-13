# 越脊 / ROOFLINE · V6

Windows 10/11 64 位。请将 ZIP 完整解压到自己的目录，双击顶层 `Roofline.exe`。这是一份独立便携包；玩游戏不用装 Godot 或 Blender，不用联网。

## 入口

| 按键 | 入口 |
| --- | --- |
| **F5** | **04 剧情模式 · 逆风之城：风蚀的边界** |
| **F7** | 衣柜：预览、选择并保存玩家外观 |
| **F9** | 天际逃亡，含 V5.1 高速规则 |
| **B** / **F10** | 原回声接力 / 高空急件 |
| **F1** / **F4** | 操作手册 / 设置 |

剧情从林渡在回湾旧城寄出的信开始。它是按章推进的可玩改编，覆盖序章、八章与尾声，不是一张无缝连起来的完整开放世界。详见[剧情与模型说明](docs/V6-WINDCARVED.md)及[原剧本](docs/WINDCARVED-SCRIPT.md)。天际逃亡的全速挑战详见[V5.1 规则](docs/V51-CHASE.md)。

## 源码和模型

可从 `source/project.godot` 用 Godot 4.5.1 打开。剧情场景、人物、皮肤和重要道具的可编辑 Blender 原件都在 `source/assets/v6/` 对应目录里；GLB 是游戏加载的版本。素材许可见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。EXE 未签名，`SHA256SUMS.txt` 可供校验。
