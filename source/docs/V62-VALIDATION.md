# V6.2 验证说明

- 使用 Godot 4.5.1。场景的模型、碰撞、材质在正常 F5 入口加载。
- `tests/v62_book_migration.gd` 检查 V6/V6.1 存档、分开写入与损坏回退。
- `tests/v62_city_contracts.gd` 隔离检查档案核验、雨棚回电话、两种跨桥报位与交付。此脚本设置单个场景的起点，不作为全章可达证明。
- 保留原 V6/V6.1 测试脚本供历史比较；路线专用的旧版脚本不是 V6.2 验收标准。
- Windows 可执行文件的包内资源在 Linux Godot 中校验和加载。真实 Windows 10/11 启动、签名与特定显卡帧率需要在 Windows 机器另外核对。

## 对可玩性的验证

全章路线测试通过真实角色控制器和碰撞，记录开场到尾声的北、东两支；故意漏跳、过早按 Enter、答错档案、错过交接后返回、赛跑重试、断桥回退及章节续档都是单独检验场景。另有只看渲染画面和街区手记的首玩抽查，从 F5 启动、摔落后的恢复、送信到拿到第一张工单，没有读取角色坐标做导航。工程脚本不拿模拟的固定处理节奏当作硬件 FPS。

- [银线、玻璃海和旧站](V62-CURRENTS.md)：高低路线、16 种拾取组合、重试及受控续档。
- [街区图和证据工作台](V62-FIELD-NOTES.md)：界面与交互回归；核证可键盘选择也可拖放，取消不会记错。

## 复现入口

源码根目录使用 Godot 4.5.1。常规回归运行 `GODOT=godot bash tools/test_all.sh`（Linux/macOS）。独立剧情路线需要可显示窗口，不能加 `--headless`：

```sh
godot --fixed-fps 60 --disable-render-loop --script tests/v62_expedition.gd -- --stress
godot --fixed-fps 60 --disable-render-loop --script tests/v62_expedition.gd -- --east --high --late-radio
```

分段关卡脚本 `v62_urban_routes.gd` 分别有普通跑和冲刺档（冲刺需在 `--` 后传 `sprint`），每档 4 次进场、78 条有向实地路段。它逐段定位起点，所以不等于连续通关。机关脚本验证配电前没有坡道碰撞、配电后确实能往返、继续与本章重来分别保留或取消坡道。
