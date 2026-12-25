# 剧情入口的实景明信片

这四张图来自 V6.4 的 Godot Compatibility 画面，不是外部照片或概念图。取景时打开精细画质，沿用默认第三人称跟随，以实际疾跑、起跳和展翼动作取得画面。只为截取不带界面的明信片临时隐藏 HUD，不改玩家游玩时的画面。

从工程根目录，以真实 OpenGL 窗口运行：

```sh
POSTCARD_SHOTS=/path/to/a/fresh/folder godot --path . --disable-render-loop --fixed-fps 60 --resolution 1152x648 --script res://tools/v64_postcard_capture.gd
```

在 1152×648 原画中按下列像素裁切，再用 Lanczos 按最终尺寸重采样。颜色来自渲染，裁切时不另调色。每次采样从一个可站立的场景位置开始，之后的跑动与展开机翼均由按键触发。

| 文件 | 原画 | 左 | 上 | 宽×高 | 最终尺寸 |
| --- | --- | ---: | ---: | ---: | ---: |
| cover-run.jpg | 1-flight.png | 12 | 205 | 852×260 | 656×200 |
| market.jpg | 0-flight.png | 0 | 103 | 1152×386 | 960×322 |
| harbor.jpg | 1-run.png | 0 | 117 | 1152×386 | 960×322 |
| station.jpg | 2-flight.png | 0 | 110 | 1152×386 | 960×322 |

首次取景用的是 Linux 软件 OpenGL，只用于原画制作，不等同于 Windows 实机或设备帧率测试。

## 连续动作预览

```sh
ROOFLINE_REEL_DIR=/path/to/a/fresh/folder godot --path . --fixed-fps 30 --resolution 864x486 --script res://tools/v64_motion_reel.gd
```

输出三个街区编号目录，每段 129 张 JPEG，落地后也留几帧。Godot 用正常物理和按键经过起跳、展翼与落地；取帧固定为每秒 30 张，供观察动作衔接，不是设备帧率。预览不录声音。
