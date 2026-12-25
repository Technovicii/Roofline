# 第三方素材与引擎

| 内容 | 来源 | 许可 / 处理 |
|---|---|---|
| Concrete Floor 02 | [Poly Haven](https://polyhaven.com/a/concrete_floor_02) | CC0。原始 1K JPG 扫描纹理。 |
| Asphalt 04 | [Poly Haven](https://polyhaven.com/a/asphalt_04) | CC0。原始 1K JPG 扫描纹理。 |
| Qwantani Dusk 1 (Pure Sky) | [Poly Haven](https://polyhaven.com/a/qwantani_dusk_1_puresky) | CC0。摄影 Greg Zaal，处理 Jarod Guest，1K HDR。 |
| Noto Sans CJK SC | [Noto CJK](https://github.com/notofonts/noto-cjk) | SIL Open Font License 1.1；项目内仅包含压缩版界面字符子集，许可证见 assets/FONT-LICENSE.txt。 |
| Godot Engine 4.5.1 | [Godot Engine](https://godotengine.org/download/archive/4.5.1-stable/) | MIT；游戏程序包含 Godot 的 Windows 导出模板，引擎许可见 GODOT-LICENSE.txt。 |

[Poly Haven 的 CC0 许可说明](https://polyhaven.com/license)。楼体、屋顶设施及角色造型由本工程制作，界面图标和音效也由本工程绘制或合成。未上传代码至 GitHub。

- [Industrial Sunset (Pure Sky)](https://polyhaven.com/a/industrial_sunset_puresky) 与 [Wasteland Clouds (Pure Sky)](https://polyhaven.com/a/wasteland_clouds_puresky)：Poly Haven / CC0。原作者 Sergej Majboroda，纯天空版本由 Jarod Guest 处理。
- 新版风声、城市底噪、鞋底触地、抓边、滑铲与比赛提示音由 tools/synth_audio.py 离线合成，不引用第三方录音。

V3 五章场景、引导、模型、开场图和音景由本工程原创。五首环境主题曲位于 assets/audio/campaign，可由 tools/synth_campaign.py 复现，不包含第三方录音。

V4 轨道、工厂、海上风场与观测站使用原创建筑和程序化场景。新增四章的原声环境音乐由 tools/synth_campaign.py 生成，无外部音源。沿用的扫描纹理及天空贴图许可同上。

V4.2 增加了 [Cliff Side](https://polyhaven.com/a/cliff_side) 和 [Weathered Planks](https://polyhaven.com/a/weathered_planks) 两组 Poly Haven CC0 贴图。完整作者、文件名和校验信息见 [RIFT_CREDITS.md](assets/materials/RIFT_CREDITS.md)。工业通道及屋面的其余细节由本工程制作。

V5 Demo 2 保留 V5 的城区装饰、天空、光照与角色美术。三个新增战役场景和独立急件模式的内容为本工程原创。新增的三章音乐由 tools/synth_d2_scores.py 离线合成，不含第三方录音。

V5 Beta 的逃亡节奏借鉴 Imangi Studios《神庙逃亡》的玩法概念，未使用其模型、图像、关卡数据或音轨。追逐节拍与音效由 `tools/synth_escape_audio.py` 自行合成。新增战役和逃亡屋顶由本工程制作，仍使用上文列出的合法材质。

V6.1 的跑酷屋顶、可落脚线路、远景、观景设施与四套脚步反馈为本工程新增，Blender 原件和生成脚本在 assets/v61。继续使用相同的 Poly Haven CC0 材质和 OFL 界面字体。关卡设计参考 EA / DICE 的《镜之边缘：催化剂》和 Techland 的《消逝的光芒 2》，没有导入这两款游戏的任何资源。

V6.2 的四个街区、站台、盐原场景、观察风标与公共应急装置由本工程建模，运行时读取 Blender 导出的 GLB；相应的 `.blend` 和源生成脚本在 assets/v62。场景沿用上表及 V4.2 的 CC0 扫描材质，新增音效在本工程合成，未从参照游戏提取任何资源。

V6.4 街区环境循环由 `tools/v64_ambience.py` 离线合成，无第三方录音。

V6.4 街区机关声音为原创离线合成，源脚本 tools/v64_responses.py，不包含录音样本或外部音乐。

西堤水声、七号泊位和车站通风口的近场声音由 `tools/v64_place_loops.py` 离线合成；同样不包含第三方录音。

## V7 Beta 视觉资产

新扩展的街区、建筑构件、道具和人物改型由本项目离线制作。工作文件与可重建脚本随相应资产目录提供；新增资源清单见 `docs/V7-ASSET-MANIFEST.json`，分区说明列出其依赖。
原有素材的来源与授权不变。文件中提到的其它游戏仅作美术和构图参考，未作为本项目的模型、贴图或关卡资源来源。

## V7 Cinema｜新增材质与地形

### 近景材质

以下 1K JPG 材质来自 [Poly Haven](https://polyhaven.com/license)，按 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 使用。源码保留所用原始贴图，运行包内为 Godot 导入后的压缩纹理。对应贴图、原始下载地址和散列见源码 docs/CINEMA-SURFACES.json。

- [Dark Brick Wall](https://polyhaven.com/a/dark_brick_wall)：Dario Barresi（处理）、Dimitrios Savva（摄影）。底色、OpenGL 法线、粗糙度。
- [Brick Wall 001](https://polyhaven.com/a/brick_wall_001)：Rob Tuytel（处理）、Dimitrios Savva（摄影）。底色、OpenGL 法线、粗糙度。
- [Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet)：Amal Kumar。底色、OpenGL 法线、粗糙度。
- [Cobblestone Pavement](https://polyhaven.com/a/cobblestone_pavement)：Charlotte Baglioni。底色、OpenGL 法线、粗糙度。

### Cinema • Three Horizons / 远岭地貌

Mapzen / Terrain Tiles (AWS). United States 3DEP (formerly NED) and global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey.

本作截取美国本土三处区域的公开高程数据，在 Blender 中重组和变形，非真实地图，不可用于导航；美国地质调查局不为本作背书。参见 [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/)、[Tilezen 数据来源](https://github.com/tilezen/joerd/blob/master/docs/data-sources.md)、[许可及署名](https://github.com/tilezen/joerd/blob/master/docs/attribution.md)。原始高程瓦片、获取地址、校验与处理代码在源码包中；游戏运行时无需联网。

项目已有的 Poly Haven 环境光、岩石、混凝土、木板材质和 Noto 字体保留原署名。新增的街区建筑主体、登高平台和现场检修操作台为本工程自建模型，未直接导入参考游戏或参考图片里的模型与贴图。

### 检修壁灯

[Industrial Wall Lamp](https://polyhaven.com/a/industrial_wall_lamp)，Kuutti Siitonen / Poly Haven，[CC0 1.0](https://polyhaven.com/license)。保留原 glTF 网格和纹理，调整材质路径及发光强度，将透射玻璃改为不透明的磨砂发光罩，Godot 中为旧港北堤、云台钟楼检修台设置局部灯光。原文件来源和散列见源码 docs/CINEMA-SERVICE-LAMP.json。

### 近场建筑重建
云台钟楼新增 Poly Haven CC0 砂岩贴图，见 `docs/CINEMA-CLOCK-HOUSE.md`。铃市西岸丝栈和旧港北堤潮务所为项目自制 Blender 网格，纹理沿用上述或原版 CC0 材质。建筑研究的图像和档案仅用于构造参考，未纳入游戏资源。详情见 `docs/CINEMA-SILK-COURT.md` 与 `docs/CINEMA-NORTH-PARADE.md`。

### 街区连续路线增补
铃市作坊街使用 [Patterned Paving](https://polyhaven.com/a/patterned_paving)，Charlotte Baglioni / Poly Haven，CC0；见 `docs/CINEMA-MARKET-THRESHOLDS.md`。渡船湾、云台站前梁拱和售票亭为项目自制，复用已署名的照片纹理；参考建筑只用于比例、构造和用途研究。见 `docs/CINEMA-FERRY-WORKS.md`、`docs/CINEMA-FORECOURT.md`。
