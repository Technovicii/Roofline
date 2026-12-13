# V5 Beta 3：Blender 美术版

Beta 3 包含 Beta 2 的全套逃亡玩法。它是单独的 Windows 便携版，不需要安装前一版或覆盖你的旧文件。

## 美术和实用改动

- 新建 Blender 模型，并以 GLB 导入 Godot。角色换可见模型，原有跑跳翻滚与抓檐动作、碰撞判定仍沿用，方便玩家保留熟悉的手感。
- 主城区与天际逃亡有新的建筑和设备模型；模型与跑酷判定分开，旧路线、落脚点和检查点保留。第 19 章《逐浪船坞》换了港口吊机；其余战役地图没有逐章重建。
- 计时路线暂停时能看本次进度、坠落次数、上个检查点相对个人最佳的时间差。自由漫游暂停显示风标进度。开启减弱镜头晃动或打开设置时，主菜单的镜头也会停下来。
- 两版都移除了跑酷过程中反复弹出的动作提示与操作指导。**F1** 手册、**T** 训练、边角导航和必要危险警示保留。

## 使用素材源

可编辑的 Blender 文件与重建脚本在 `source/assets/beta3/`。运行 Windows 版本与用 Godot 打开源码都不要求安装 Blender；要修改可编辑模型时才需要它。导出格式见 [Godot 4.5 的模型导入说明](https://docs.godotengine.org/en/4.5/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html)。

参见 [Beta 2 逃亡更新](BETA2-UPDATE.md)、[城区模型与性能](BETA3-CITY.md)、[逃亡场景套件](BETA3-ESCAPE-ART.md)和[角色模型](BETA3-RUNNER.md)。
