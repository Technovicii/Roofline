# 北堤潮务所｜近场整栋重制 B

从原渡口纵向过桥，在北堤左转沿堤到装卸架。原来那栋统一用橙色横梁、整排直窗和条纹棚的过渡建筑，在 B 版本中成为独立三层小型潮务所。保留原来可跑的屋顶轮廓、高度、检修盘、街面读表点、外墙抓攀和旁侧原台阶。

- 四立面以连续承重砖墩、券拱和石基组织；装货门用铆接铁板、拉筋和可见铰接件。窗内移约 0.42 米，玻璃、嵌套窗框和部分封堵的扇页均独立建模。由斜角近看能看见窗套侧壁，不依赖高光或贴图画深度。
- 角部错缝砖、空鼓补砌、水平压顶、檐下托砖、带滴水的小斜窗台、铸铁落水管和固定圈为立体实体。屋顶重做成锁边铁板、短缝、泄水口和低型检修盖，视觉高点控制在原踏面数厘米内；未在屋顶新增玩家会卡住的物件。
- 新房屋模型六个 Blender 网格。从旧地块和后叠窗墙中精确减去 2,574 个旧房屋图元，保留同一分区里的廊道、立柱和架空踏面；挂架四个 Blender 网格去掉已被新建筑代替的旧窗附着部件，保持原踏面、三段抓梁和近场 PBR。没有新碰撞、没有修改旧碰撞、没有放大地图边界。这是现有建筑变化，不是扩区。
- 远景、其他房屋和渡口不在本阶段替换范围。此版不是 Windows、RTX 5060 或 5600U 帧率实测。局部薄檐和立体砖边在极低分辨率远视也可能少量闪烁。

## 参考与使用许可

参考的是实物构造，未导入照片或原建筑模型。
- [Liverpool Stanley Dock 北仓，Historic England](https://historicengland.org.uk/listing/the-list/list-entry/1359841)：细铁格扇和节砖券头。
- [Great Howard Street Bonded Tea Warehouse，Historic England](https://historicengland.org.uk/listing/the-list/list-entry/1298760)：砖厚墙、铸铁柱梁与窗台、铁质仓门、按防火逻辑分隔的老港仓。
- [Vulcan Street warehouse，Historic England](https://historicengland.org.uk/listing/the-list/list-entry/1392859)：早期封闭防火楼梯、装货开间、片状铁门和内承重体系。
- 实际使用 [Brick Wall 001](https://polyhaven.com/a/brick_wall_001)、[Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet) 与已有 [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02) 的漫反射、粗糙度和法线。这些由 Poly Haven 按 [CC0](https://polyhaven.com/license) 发布；许可和路径列在 `docs/CINEMA-SURFACES.json`、`THIRD_PARTY_NOTICES.md`。没有新增第三方打包依赖，离线即可打开。模型、布局和顶点风化为项目原创。

## 复建

工程应已安装 A 的旧港、可攀装卸架和共享材质模块。B 为独立 overlay；不要在旧的玩家存档里覆盖原项目。同名资产的编辑版在 `assets/cinema/harbor/source/{NorthParade,NorthRack}.blend`。用于导出的两个 Blender Python 文件保存于同目录。提前备份手动改过的模型，再用 Blender 4.3.2 和 Godot 4.5.1：

```sh
blender -b -t 2 --factory-startup --python-exit-code 8 --python assets/cinema/harbor/source/north_parade.py
blender -b -t 2 --factory-startup --python-exit-code 8 --python assets/cinema/harbor/source/north_rack.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/cinema_harbor_hero.gd -- model quay
godot --headless --path . --fixed-fps 60 --script res://tests/cinema_harbor_hero_clearance.gd
godot --path . --disable-render-loop --resolution 1280x720 --fixed-fps 60 --script res://tests/cinema_harbor_hero.gd -- model photos
```

程序对 A/B 使用相同原始 Godot 玩家的相机与视野，固定观察点用出生位和观察俯仰取景。外墙抓攀照在真实按键引发的挂梁状态采集。无传送的从渡船出生到屋顶测验见 `-- model quay`。关闭 HUD 便于看建筑，不是 Blender 预览或渲染后期。

修正后独立候选验证：Linux 无头 Godot 4.5.1 中无传送往返 24/24，读表→四抓→屋面检修→落地 28/28。发版前额外将实墙和石檐的包边收回测绘面，不让实际玩家经过时穿入砖表。第一、第三人称共 781 个时步、10,934 条身体与相机线段，未命中新房屋和装卸架网格（20/20）。这组检查只覆盖所列路径和视角，不是任意位置的全包围体保证。
