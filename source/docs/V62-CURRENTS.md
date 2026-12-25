# V6.2 · 风标、盐晶和旧站的按键回归

**方法。** Godot 4.5.1。脚本只预置独立的章节解锁存档，经过主菜单 F5、Enter 进入剧情；沿实地测点发送移动、冲刺切换、跳跃、攀爬、滑铲等按键。没有改角色坐标、强制飞行、替玩家收集或直接设置剧情进度。地图中的交互使用 Blender 标记和角色的真实轨迹；测点不参与正式游戏的转向或判定。

在源码根目录运行（命令中的 `godot` 替换成自己的 Godot 4.5.1 路径）：

```sh
godot --headless --fixed-fps 60 --script res://tests/v62_currents.gd -- --chapter=2 --fast --retry
godot --headless --fixed-fps 60 --script res://tests/v62_currents.gd -- --chapter=3 --fast --fall
godot --headless --fixed-fps 60 --script res://tests/v62_currents.gd -- --chapter=3 --mask=5 --reload-late
godot --headless --fixed-fps 60 --script res://tests/v62_currents.gd -- --chapter=5 --first --fast --halt --reload
```

**实测。** 2、3 章分别跑过 `--mask=0` 到 `--mask=7` 共 16 种取舍，逐位核对结果。三位分别为沿途第一、二、三处（权值 1、2、4）。例如 5 只取第一和第三；原生 OpenGL 另验两段回放的实际资源与顺序。两章都可以不收集。银线器械线一次未重试的实跑约 17.02 秒；关闭疾跑走常规线约 29.67 秒，慢于小周也能继续。

- 2 章：暂停计时不走；重试回到起点，不带上次的风标。
- 3 章：故意错过第二热涌，确实掉落、回到 120 m 岛；第一段保留，第二段不误算，可重跑收齐。进入白岭后退出并读档，采音仍带入夜谈。
- 5 章：上下线路均可到达。录音后玩家自己走到月台尽头，7 排灯随行亮起；停下看人影和不停步的回应不同。单纯暂停不会算成驻足。检查进站、挥手、列车远去后的空月台和读档。

共 18 次附加回归分别使用 30 和 120 的固定处理节奏，每档 9 次。这里的 `--fixed-fps` 是模拟输入节奏，**不是硬件帧率测试**。原生画面检查用 Linux OpenGL 兼容渲染器，不代替 Windows 实机验收。测试中 `--walk` 表示关闭疾跑，仍须跳跃和跨障；`--fast` 是技巧线；`--mask` 可在分岔点混合两线。成功会输出 `CURRENTS … failed=0`。
