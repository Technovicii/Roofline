# 七号泊位｜茶栈、票房和弧拱候船廊

本阶段是在 C2 渡口基础上重做三种近身空间的形体。渡口位置、雾号、北堤潮务所、木桥警示边、远岸、地形、灯塔和 1,769 个原港口固定实体不动。没有新增碰撞、可走屋顶或地图面积。

- **临水茶栈**：原西立面一排等宽等高的窗改成窄装货门及高窗、较宽的深收服务台、较低的茶室侧翼。三个不同高度的折檐各有收边、檐沟、托木和真实深度；可透过服务窗看到内收的搁板和陶器。保留茶栈可踩的原 3.61 m 顶面，不在路线中摆一座会穿过去的假坡顶。
- **石面票房**：保留既有钟楼与走廊屋顶，把东立面改成偏轴的大石券和低售票台。五面折出的上部票窗有独立底托、窗框及立角，另一边仍是承重砖墙，不按茶栈模板重复。窗台不是可通过的室内入口。旧票房 3.27 m 顶接触及原廊顶维持。
- **开敞候船罩**：不再像一块厚方盒悬在四根柱上。底部五榀弧形铁肋和两侧小腹杆接到既有柱基，透过廊下能看见下一榀结构。上方是与原 3.619 m 接触等高的薄检修踏面，两侧不加假墙。外墙旁的新增凸件只做饰面，不是新的抓点。
- 路线开头仍是原 F5 旧港渡口。穿过茶栈边、票廊下，踏过旧木桥到原北闸口。桥宽、临水提示、通道方向和原任务没有变。

形体参考 [Woodside Ferry 的铸铁支檐与售票厅](https://historicengland.org.uk/listing/the-list/list-entry/1219049)、[Hythe Pier 的铁构与木候船室](https://historicengland.org.uk/listing/the-list/list-entry/1476460)；没有拷贝其相片或建筑模型。实际贴图同 C2，来自原项目内已注明许可的 Poly Haven CC0 砖、木、锈铁和石地，未引入新的下载资产。见 `docs/CINEMA-FERRY-WORKS.md`。

## 复建与验收

D 只把 `cinema_ferry_front.gd` 的资产路径改为独立的 `FerryWorksD.glb`。C2 旧几何没有覆盖；如需撤回可恢复原路径。D 沿用已核对的 C2 局部旧饰面剔除逻辑和表面材质，并保有可编辑的 `FerryWorksD.blend`。

在工程根用 Blender 4.3.2 / Godot 4.5.1 复建。重烘焙会覆盖同名文件，先备份人工编辑。可选的 Noto CJK 仅用于生成字形，运行时已烘成网格。

```sh
blender -b -t 2 --factory-startup --python-exit-code 8 --python assets/cinema/harbor/source/ferry_works_d.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/cinema_ferry_forms_clearance.gd -- balanced phase-c
godot --path . --disable-render-loop --resolution 960x540 --fixed-fps 60 --script res://tests/cinema_ferry_forms.gd -- balanced phase-c photos
```

两版均从原 F5 菜单选旧港，以同一组键鼠停靠茶栈、票房机位，使用游戏正常第三人称相机，无中途传送、自由相机或图像修改。采样仅覆盖这条正常跑动路线，不声称所有自由跳跃位置都检查过。未在 Windows 或用户的实体显卡上跑过。

本次模型为 64,647 个三角形，沿用七个材质批次。无头同路线及三处顶面投影（距原台面 ±14 毫米）23/23；1,001 个正常姿态、11,011 条身体与相机线段没有发现新模型侵入。原茶栈雾号仍可走近用 E 操作并完整解题（28/28）。

把本阶段覆盖到 C2 时，先用 `mount.patch` 选 D 模型，再用 `ticket_trim.patch` 收拾旧票窗外框。后一个补丁仅在原东窗装饰的实际盒内多剔出 232 个旧图元（两组窗框），不改模型、桥、任务和碰撞。补拍票窗可使用 `tests/cinema_ferry_counter.gd`：从 F5 渡口原点实际走到票窗正面，按原 V 键切到第一人称；没有临时观察相机。
