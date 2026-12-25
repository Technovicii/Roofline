# 铃市西岸丝栈

从 F5 进入铃市。穿过旧钟街的西水道，抵达西岛后沿窑院半高砖墙继续向西。两条旧横巷的尽头都可以沿原高度进入新丝栈，没有加载门或传送点。左、右分别可绕至后巷，也可穿行砖券下方的底廊。地图上新增「西岸丝栈」，这不是原剧情的必经点。

- 平面外沿 X=-220 至 -180，Z=19 至 58，地坪标高 0 m。北入口中心 Z=29.5，南入口中心 Z=50.5；旧地面接缝处保留 0.125 m 支撑重叠，没有高度台阶。地坪的 1,560 ㎡电算占地不等于可走面积。
- 对碰撞做 0.5 m 取样，使用原人物的站立胶囊半径 0.32 m、高度 1.78 m，检查真实地面和净空。从旧巷相连的地面估算约 1,150 ㎡，不含上层屋顶平台。该估算是碰撞采样，不代表每一块砖或家具都作为单独的碰撞体。
- 南侧从木质装卸垛开始，往北撑越 1.08 m，跳抓 3.18 m 装货廊，再抓 5.35 m 铁架与 7.56 m 屋顶检修步道。栏杆断开的一侧可落回院中。不可借砖瓦视觉斜面跨进厂房实体中。日常走路不用爬墙，老街其它路线没有改。
- 工程保留原区域的坐标、旧档案结构、碰撞图和原跌落深度。新增西岸界只在明确的地坪矩形内生效；矩形外沿和跌落仍用现有回复逻辑。图上不是对所有远景开放。

## 原创模型与资料

新模型借鉴[富冈制丝厂](https://whc.unesco.org/en/list/1449)的砖填木骨结构、[Ditherington 麻纺厂的实测记录](https://historicengland.org.uk/listing/heritage-gateway/results/record/2f000900-da89-446c-af1a-55ae6fb05a9d/MSA3360)的柱梁承托浅砖券，以及[Rowley 老宅和砖楼](https://historicengland.org.uk/listing/the-list/list-entry/1254524)并用的砖木体系。不是对任何单一真实建筑的复制，不附带参考网页的照片、图纸或立面贴图。工坊窗洞、内架毛毡绸卷、装货区地坪、石板引导线、折线窗台、吊轮、电镀件、低檐瓦、木纹方向、落水管和真几何砖券由 Blender 模型提供。底廊近窗把玻璃与内框、织物和暗背板拆开，不再用不透明灰板代替。装货院的两簇小工位布置在原护沿内，不侵入双入口或跳攀落点。

使用工程已有的 Poly Haven 扫描贴图，均 CC0：[Brick Wall 001](https://polyhaven.com/a/brick_wall_001)（Rob Tuytel、Dimitrios Savva）、[Dark Brick Wall](https://polyhaven.com/a/dark_brick_wall)（Dario Barresi、Dimitrios Savva）、[Cobblestone Pavement](https://polyhaven.com/a/cobblestone_pavement)（Charlotte Baglioni）、[Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet)（Amal Kumar）、[Cliff Side](https://polyhaven.com/a/cliff_side)、[Weathered Planks](https://polyhaven.com/a/weathered_planks)、[Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02)。授权明细随项目原第三方声明交付。没有额外下载并重复携带已有纹理。

源 `assets/cinema/silk/source/silk_court.blend`，构建脚本 `silk_court.py`。在整个项目里打开 .blend，保留相对材质路径。原生渲染为 `silk_court.glb`，重建可运行 `blender -b -t 2 --factory-startup --python-exit-code 1 --python assets/cinema/silk/source/silk_court.py -- .`，然后在 Godot 4.5.1 重新导入。模型有 67 个按部位和材质合并的网格，约 12 万三角形，远距隐藏应用于视觉层，与可站立支撑无关。Windows 与集显真机性能仍应专项验证。

## 可重现验收

- `godot --headless --fixed-fps 60 --path . --script res://tests/cinema_silk_walk.gd -- full fall`：从 F5 初始出生点走到扩区、穿底廊、攀台回地、从另一个口返回、故意越出围沿复位。只有带 `full` 才不做起点测试定位；截图记录脚本状态。实际图形窗口下使用鼠标事件，无图形时使用等价的角度。
- `godot --headless --fixed-fps 60 --path . --script res://tests/cinema_silk_surface.gd`：以可走网格核实面积与关键落脚面。
- `godot --headless --fixed-fps 60 --path . --script res://tests/cinema_silk_contract.gd`：对照旧候选记录完整的原碰撞/地图数据摘要，仅另外记录新丝栈独立碰撞，便于明确审查。
