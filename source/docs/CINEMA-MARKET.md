# 铃市 · 药房过巷与山城茶埠

## 到哪儿玩

从 F5 进铃市，在出生广场沿花婆婆和春茗之间的西巷走，过织院向北转。药房在左，织院在右。两楼之间有一条四米宽的窄巷，左侧是绿铜框的透光窗台，右上方是高一层的木布廊。所有原来的斜道和屋顶仍在，**不必经过这条巷子才能推进原剧情**。

按默认键位：

1. 走到绿窗台下，离边缘约一步，面向左侧药房。按住 W，点空格起跳，按 E 抓沿；挂住后松开按键，再按空格攀上 2.55 米的玻璃窗台。
2. 转身朝巷子对面稍靠北的木布廊。按住 W 往前跑一小步，点空格斜跳横穿巷子，落到 4.09 米的平台。这里不必按 E，也不用冲刺。
3. 转回左侧药房，朝斜前方原来的屋顶起跳，按 E 挂住边缘，再按空格翻上 6.40 米的屋面。屋顶检修位在屋沿内侧，留出了落脚和操作的空间。
4. 失手可以在原巷子重试，或从窗台和布廊下直接穿过。走到药房南侧可回街面。任务装置、提示和进度由独立任务系统负责。

## 制作与约束

- 入口附近分别制作花架、蒸笼与汤碗架、纸伞陈列、茶铺柜板和灯柱。茶铺的秤与茶罐留给现场装置；早餐摊原本会随任务变化的餐点没有烘进静态模型。
- 靠近落脚处能看到金属收边、瓦当、坡道防滑肋、木板拼缝、旧瓷花盆。金钟塔和旧报时亭使用与各自建筑高度匹配的两套檐口。旧的悬空山脊小屋不再实例化；桥灯沿用场景原有的应答材质。
- 游戏内是 Blender 导出的 GLB、预先记录的摆放矩阵和 Godot 的 MultiMesh；没有把参考图当背景。岸外山城、远村和渡槽是远景，不是能走上去的地图扩展。全景中的建筑采用不同楼层、山墙、错层屋顶、作坊天窗等轮廓。可探索的部分仍以原来的街巷和屋面为主。
- 这套新增 GLB 有 45 个网格，源网格共 156,620 个三角形，17,195 次摆放，按空间和画质分批；这些数字不是单帧渲染量。画质档可以减去装饰，但两块可落脚面在所有档位都保留。没有另加实时光源、相机或每帧生成建筑的脚本。
- 两个新增碰撞由单独的 ApothecaryCrossing 节点持有。金属窗台中心 (-31.34, 2.3825, -18.655)，尺寸 (1.32, 0.335, 1.93)；木廊中心 (-28.925, 3.871, -22.035)，尺寸 (1.85, 0.438, 3.57)。单位为米，坐标顺序为 Godot 的 X/Y/Z。原 1,247 个形状和 31 个锚点未改，完整场景多了两块可以真实挂住、站立的支撑。
- 旧版 v7_market_freeze.gd 比较的是整张地图的全部碰撞，故不能作为新增实物后的通过标准。它保留在工程中作为历史基线。新测试 cinema_market_freeze.gd 仍比对原始两个摘要，另逐项核对新增碰撞、脚步声类型和可见面。该测试不修改旧摘要。

## 源文件与核验

从工程根目录执行。普通玩家无需安装编辑器。推荐 Godot 4.5.1、Blender 4.3.2、Python 3（Pillow 与 NumPy）。

```sh
python3 assets/cinema/market/source/hedges.py
blender -b -t 2 --factory-startup --python-exit-code 1 -P assets/cinema/market/source/teabank.py -- .
python3 assets/cinema/market/source/check_teabank.py
godot --headless --editor --path . --import

godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_freeze.gd
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_contract.gd
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_contract.gd -- economy
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_crossing_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_crossing_test.gd -- recover
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_crossing_sweep.gd
```

- 打开 assets/cinema/market/source/teabank.blend 可以编辑原网格；运行同目录 layout.py 可按 FOCUS 和 RANGE 建立一份局部摆放预览集合，默认是这条窄巷。该预览只展示新增对象，不是完整舞台。Blender 节点的材质用于建模预览，最终外观以 Godot 中的纹理、着色器、光照和雾为准。
- 贴图和 Blender 建模工具复用了工程里的 assets/v7/market 与 assets/materials 资源，需保留原相对路径。远山、街面和木板使用工程中的 Cliff Side、Concrete Floor 02、Weathered Planks；本轮新增 [Dark Brick Wall](https://polyhaven.com/a/dark_brick_wall)（Dimitrios Savva、Dario Barresi）及 [Cobblestone Pavement](https://polyhaven.com/a/cobblestone_pavement)（Charlotte Baglioni）。均为 Poly Haven 的 CC0 资源。新模型、窗台、屋面构件和植被剪影为本项目制作。
- 全程测试从菜单按 F5，进入铃市后从默认出生位置步行进巷。它不传送人物；无图形窗口时只用数值转向代替无法捕获的鼠标。有图形窗口时使用鼠标事件，截图隐藏界面。把环境变量 MARKET_V7_SHOTS 设为已有目录后，可用图形模式的 --fixed-fps 60 --disable-render-loop --script res://tests/cinema_market_crossing_test.gd -- selected 33-hold 35-transfer 39-grip 保存实机帧。另一个取景脚本 cinema_market_seats.gd 会将人物放到固定位置，只适合对照同机位的画面。
- 容差测试每次从街面恢复，在第二跳前改变助跑时间和转向，取 1 到 8 个固定物理帧、-9° 到 +9° 的 7 个方向，一共 56 组。这是脚本化物理验证，不等同于玩家实测、真实硬件帧率或 Windows 启动验证。
