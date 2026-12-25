# 铃市 · 西街连续步跑样段

从 F5 的铃市原出生广场出发，经春茗与花摊前街，沿西街绕到织院与药房之间，再沿烘房和钟楼后缘回到北口。这不是指定路线或新任务，其它路依旧能正常走。原市、原抓攀和桥、丝栈的位置、交互和存档都不变。

- 花摊与茶铺是一层向外开的销售接待空间；有搁架、短码墙、不同雨棚及门楣，不把原茶秤占掉。织院用大木枱口、织架采光和窄透气木窗；西池低石基的木格窗与药房两层陈列窗有不同进深；烘房以砖券、铁带门扇和高位通气孔区分。窗内是玻璃、木框和陈列构成的几何，不是二维窗面印图。不声称可走进原有实体建筑：门扇明确闭合，碰撞仍是原地块。
- 两段铺石的方向、宽度和材质随街转折；排水沟贴檐口和门槛，沟盖和粗铺石基本与原地面齐平。保持原坡和平台，不加碰撞、不改落脚反馈。次要旧色带仅在覆盖的样段被低反差石铺取代，其他区域保留现有导向。
- 用源 Blender 建模，实时由 Godot 4.5.1 加载 GLB。为避免旧立面穿模，在六个局部体积内过滤完全落入体积的旧可见三角面，原屋顶地面、实物跳抓平台及所有 StaticBody/Shape3D 对象不动。远距省略样段装饰，不改变可玩地形。
- 这是全场景视觉施工的可玩样段，尚不代表整个铃市或所有画质档已达到摄影级，也不代表 Windows/真实 PC 帧率实测。

## 参考与许可

- [UNESCO 平遥古城](https://whc.unesco.org/en/list/812)和[平遥庭院恢复项目](https://whc.unesco.org/en/canopy/ping-yao/)：正式建筑资料，参考商铺前厅、巷道和内院比例，不分发网页照片。
- [Historic England 历史店面讲座](https://historicengland.org.uk/education/training-skills/training/webinars/recordings/webinar-on-talking-shop-an-introduction-to-historic-shopfronts/)与[店面设计导则](https://planningconsult.rbkc.gov.uk/shopfront.spd.2010/viewCompoundDoc?partid=1308916)：参考墙脚、招牌与进深关系，不照搬英国商铺整栋建筑。
- 新增扫描资源：Charlotte Baglioni，[Patterned Paving](https://polyhaven.com/a/patterned_paving)，Poly Haven CC0，原始 1K JPG 三张，每块纹理覆盖 2m。供应者 API 的 MD5：底色 77b0380803171d6f6812d922a3ef8963，GL 法线 85715fc806d54fa3ebb865377ac53635，粗糙度 a952521ac3046fbb4bb5b19a93ff5cf5。其余复用工程内已有 CC0 石面、砖面、木纹与氧化金属扫描，见 THIRD_PARTY_NOTICES.md。
- 可编辑源：assets/cinema/market_c/source/thresholds.blend；重建：blender -b -t 2 --factory-startup -P assets/cinema/market_c/source/thresholds.py -- . 。保留项目内相对贴图路径。Godot 导入器使用几何 UV/法线重新生成切线。

## 同路线验收

godot --headless --fixed-fps 60 --path . --script res://tests/cinema_market_street_c.gd -- baseline 临时关闭样段替换层。去掉 baseline 即完整采用本样段。两组均从 F5 出生点以相同键盘和观察方向跨街，无中途定位；测试在机位记录 FOV、方向、固定帧和落点。原药房抓→横跳→再抓独立复跑 res://tests/cinema_market_crossing_test.gd。

正式导入只新增 res://assets/cinema/market_c/thresholds.glb 与三张 paving_*.jpg。用 Godot 4.5.1 编辑器标准导入，开启 GLB Ensure Tangents；贴图均开 Mipmaps，paving_nor_gl.jpg 设为 Normal Map（OpenGL 方向，不翻绿通道），另两张用默认色彩空间，粗糙度作为非颜色线性通道采样。正式包使用编辑器生成的最新 .import、.md5 与资源映射，测试台临时 ImageTexture/PackedScene 缓存不随包交付。
