# 云台钟楼铸造站房与检修挑廊

本次样板仅覆盖钟楼站房三个临街面及技术基座。并非给旧方盒换纹理：南立面以双开门与高拱牵引视线，西面有高低窗和屋顶悬挑；石基、柱脚、砖墙拱楔、窗棂、窗台和压顶均建为独立截面。玻璃与窗后暖色灯件分开，玻璃到最外一圈拱线约 0.74 米。看得见窗后空间，但门洞保持关闭，未打通旧站房实心碰撞。

北墙的配电装置、原三处攀爬接触、钟楼屋顶、旧表盘与高处信号塔不用新脚本接管。保持旧街区、旧任务、地图外界与落地判定。只增加连通的两处屋顶平台，合计约 20.2 平方米：
- 从原钟楼西边缘 7.05 米标高进入检修挑廊，再转向避车湾。
- 避车湾北侧向下落到原 5.35 米站棚顶。落差 1.70 米，可抓边爬回检修廊。这里不是扩张地图外界，也不是可走新城区。

## 资料来源

- 历史结构参考：[Historic England，Manchester Victoria 站房](https://historicengland.org.uk/listing/the-list/list-entry/1254725) 的砂岩墙、圆拱门窗、铁与玻璃；[站前雨棚档案](https://historicengland.org.uk/images-books/photos/item/IOE01/14728/20) 的钢柱和接合。另参考 [Historic England，St Pancras](https://historicengland.org.uk/listing/the-list/list-entry/1342037) 和 [Network Rail 站史](https://www.networkrail.co.uk/who-we-are/our-history/iconic-infrastructure/the-history-of-london-st-pancras-international-station/) 的铸铁与砖石的分工。只作建筑造型参考，未复制档案图片、标识或原地标网格。
- [Old Sandstone 02](https://polyhaven.com/a/old_sandstone_02)，作者 Dimitrios Savva。实尺 1.5 米；取 1024×1024 的 diffuse、normal GL 和 roughness，按实际尺度铺于门洞石楔、窗台和柱基。材料适用 [CC0 1.0](https://polyhaven.com/license)。来源直链为 https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/old_sandstone_02/old_sandstone_02_diff_1k.jpg 、同目录的 old_sandstone_02_nor_gl_1k.jpg 和 old_sandstone_02_rough_1k.jpg。无第三方整楼模型。
- 检修铁板及砖墙沿用云台北墙的 [Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet)（Amal Kumar）和 [Brick Wall 001](https://polyhaven.com/a/brick_wall_001)（Dimitrios Savva、Rob Tuytel），Poly Haven CC0。其他钟楼立面、结构及可走网格为此分支 Blender 原创建模。

## 打开及重建

完整工程中的 assets/cinema/station_hero/source/CastingHouse.blend 为可编辑模型。脚本重建会覆盖生成文件，请先备份手工修改。

~~~sh
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station_hero/source/remnant.py
blender -b -t 2 --factory-startup --python-exit-code 2 -P assets/cinema/station_hero/source/casting_house.py
godot --headless --editor --path . --import --quit
godot --headless --fixed-fps 60 --path . --script res://tests/cinema_station_gangway.gd -- verbose
~~~

原静态批次将钟楼和右岸邻楼一起合并。remnant.py 只从原可编辑场景提取同批次里的邻楼、旧广播塔和钟楼保留的北墙。运行时按同名材质槽复用原材质，然后隐藏原合批，不清除任一旧碰撞或旧灯。新挑廊逐块核对导入包围盒与测绘值，无法匹配时保持原批次，并且不挂新接触。新增的石材法线与粗糙度是渲染细节，不影响抓边。

图形验证仅包括 Linux Godot 4.5.1 OpenGL 兼容软件渲染；同镜头对照使用角色原相机，固定输入和相同画质，不是 Windows、核显或独显性能指标。
