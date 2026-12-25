# 旧港｜七号泊位、茶栈与北堤水工

这一阶段改的是玩家在旧港第一分钟真的经过的码头，不是远景布景。从 F5 旧港原始渡口出发，先看到港务票房和临水茶栈，中间的候船雨罩可以走穿。沿主通道一直向北，踏上木栈桥，再到泵站和原闸口。已经重建的北堤潮务所和三层装卸架不变。

- **票房**：厚砖墙、深铁窗、带返边的石窗台与铸铁柱；票窗之间以实墙承重。保留票房之上的钟楼、原屋面和攀登接触点。
- **茶栈**：木板基座、格扇、原雾号装置的齐平底板、低檐沟与紧固件。条纹棚替换为有真实厚度的折边雨篷，撑杆在本来就不可通过的接触边以内。原用门、互动位置和可上屋面保留。
- **候船罩与泵站**：开放候船雨罩和旁侧票廊由圆铁柱、梁和可见节点承重。过桥看到的泵站有独立的矮券和铁质装卸闸，不复用茶栈窗型。留着原泵站的屋顶风机、既有屋顶接触、老走道和剧情入口。
- **栈桥和地面**：老栈桥同样宽长，薄木板与接缝按真实跨度分段，有铸铁腹杆、螺栓、石墩鞋和泄水口。铺装沿东、西排水缝组织，低洼石面按粗糙度和深浅变化，不铺一块完整镜面。画面中远处的其他码头与吊机不包含在本轮。

不增加边界、新物理体、近路和任务，不改变碰撞、导航或原操作。厚窗后面仍是原房屋实体，本轮不把它宣传为可进的新室内。灯罩属于模型，不新增影响性能的投光灯。

## 参考与许可

- [Woodside Ferry Booking Hall，Historic England](https://historicengland.org.uk/listing/the-list/list-entry/1219049)：售票厅与铸铁柱支檐的分工。
- [Hythe Pier，Historic England](https://historicengland.org.uk/listing/the-list/list-entry/1476460)：木铺面、下部铁结构与候船间的联系。
- [Bristol Severn Shed，Historic England](https://historicengland.org.uk/listing/the-list/list-entry/1209838)：货物处理建筑与办公室的差异。
- [The Railway Goods Shed and Warehouse in England，Historic England](https://historicengland.org.uk/images-books/publications/railway-goods-shed-and-warehouse-in-england/the-railway-goods-shed-and-warehouse/)：装卸口、百叶和遮雨檐。以上照片、出版物和模型本体都未复制入项目。
- 漫反射、法线、粗糙度使用已有 [Weathered Planks](https://polyhaven.com/a/weathered_planks)、[Brick Wall 001](https://polyhaven.com/a/brick_wall_001)、[Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet) 与 [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02)，均为 Poly Haven [CC0](https://polyhaven.com/license)。为缩小体积，GLB 不重复封装运行时贴图；编辑版 Blender 包含材质。英文和中文标识已变成原创牌面网格，不依赖系统字库；重烘可选系统 Noto Sans CJK。

## 复建

从工程根目录运行 Blender 4.3.2 与 Godot 4.5.1。烘焙会覆盖同名文件，手工编辑后先备份。

```sh
blender -b -t 2 --factory-startup --python-exit-code 8 --python assets/cinema/harbor/source/ferry_works.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/cinema_ferry_walk.gd -- phase-c balanced
godot --path . --disable-render-loop --resolution 960x540 --fixed-fps 60 --script res://tests/cinema_ferry_walk.gd -- balanced phase-c photos
```

导入的是本项目的 `FerryWorks.glb`，场景中是七个网格材质批次，不是运行时生成结构。安装阶段仅从历史版本兼容层中剔除蓝/橙旧窗墙、梯架饰面和栈桥过时面片；不改原导入文件或逻辑碰撞。依据测绘包围范围与图元计数，失配时不遮原房屋。运行时不用联网。

取景从 F5 菜单选旧港，保持正常角色镜头和地图加载；使用真实键鼠输入沿同一条路停靠，隐藏 HUD 方便比较。没有途中重生、传送、自由摄影机或图像后期。取景只是若干走到的停靠点，不是录制影片。960×540 平衡档及无窗口物理测试记录是 Linux 上的自动化场景验证，不代表 Windows 或特定显卡的体验。第一轮 1280×720 软件 OpenGL 在本测试环境被终止，不声称该条件通过。

源运行资产为 62,147 个三角形；以确定的测绘范围剪除三层历史饰面合计 38,335 个图元。当前分支回归：原 F5 生点不中途传送，沿茶栈、票房、栈桥到原闸口，1,001 个 60 Hz 物理时步，旧版 14/14、新版 16/16；六次画质切换及原镜头 13/13，原雾号装置操作 28/28，北堤原读表、抓攀、屋顶检修、落地 28/28。物理时步数量不等于帧率。旧港主线、地图尺寸和 1,769 个原固定实体未改。

修订版将桥沿提示改为原踏面内约 16 厘米的断续磨浅木色，保留临水边界提醒，不恢复高亮橙条，不影响摩擦或抓取。只放大茶栈的识别字面及牌面反光，不提高整排窗户亮度。
