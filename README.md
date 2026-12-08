# 联动实验室 · 智能宿舍自动化规则编排应用

## 一、项目简介

面向智能宿舍场景，提供一个“满足条件时执行设备动作”的自动化规则编排工具。用户可以在模拟环境中调整室温、光照、空气指数，配置自动化规则，由规则引擎计算触发结果，驱动照明、空调、窗帘、风扇四类设备联动，并记录每条规则的触发条件、设备动作、执行顺序与冲突处理结果。规则、环境、设备状态与执行记录均在本地持久化，退出应用进程后重新打开可恢复。

## 二、开发环境

- DevEco Studio：26.0.1.290
- HarmonyOS SDK：API 26（HarmonyOS 26.0.1）
- 运行平台：手机（phone）模拟器 / 真机
- 语言与框架：ArkTS、ArkUI 声明式开发范式、Stage 模型

## 三、功能清单

- 四类可控设备：照明灯、空调、窗帘、风扇。
- 三项模拟环境数据：室温（℃）、光照（lux）、空气指数。
- 规则管理：新增、编辑、启停、删除规则；内置四条示例规则，其中“高温高湿联动降温”为双条件 AND 规则。
- 规则引擎：条件求值、多条件 AND/OR、按优先级排序执行、同设备冲突覆盖与执行顺序记录。
- 场景演练：调整 Mock 环境后一键演练，观察设备联动与执行日志。
- 持久化：基于 Preferences 保存规则、环境、设备状态与执行记录，重启恢复。
- 单元测试：覆盖正常、边界、异常三类共 7 条用例。

## 四、目录结构

```
smart-dorm/
├── AppScope/                     # 应用全局配置
├── entry/
│   └── src/main/ets/
│       ├── entryability/         # 入口 Ability
│       ├── model/                # 数据模型 Models.ets
│       ├── engine/              # 规则引擎 RuleEngine.ets
│       ├── store/                # 持久化封装 PreferenceStore.ets
│       ├── viewmodel/            # 状态中枢 DormViewModel.ets
│       ├── pages/                # Index.ets 主页、RuleEdit.ets 编辑页
│       └── entryability/
│   └── src/ohosTest/ets/test/   # 单元测试 RuleEngineTest.ets
└── docs/                         # 需求说明书、测试日志、运行截图与录屏
```

## 五、运行方法

1. 用 DevEco Studio 打开本目录，等待工程同步完成。
2. 选择手机模拟器或连接真机，点击运行安装应用。
3. 在主页拖动滑块调整环境数据，点击“开始演练”查看设备联动与执行记录。
4. 点击“新增规则”或规则卡片“编辑”可配置条件与动作；开关可停用规则。

## 六、测试说明

在 DevEco Studio 中打开 `entry/src/ohosTest/ets/test/RuleEngineTest.ets`，右键运行 ohosTest 单元测试；也可在命令行通过 `aa test -b com.example.smartdorm -m entry_test -s unittest OpenHarmonyTestRunner` 触发。用例覆盖：双条件触发、单条件补光、阈值等值边界、优先级冲突覆盖、空条件/非法阈值、环境越界兜底、停用规则跳过。在手机模拟器上真实运行结果为：Tests run: 7，Failure: 0，Error: 0，Pass: 7，Ignore: 0，全部通过。完整控制台日志见 [docs/ohosTest-测试日志.txt](docs/ohosTest-测试日志.txt)。

## 七、运行录屏

完整运行演示录屏（冷启动联动 → 执行记录 → 强制停止进程后重启恢复）：

[运行演示录屏 demo-run.mp4](docs/screenshots/demo-run.mp4)

## 八、运行截图

主页默认环境为 30℃、光照 300lux、空气指数 70；高温高湿规则触发后空调与风扇联动开启：

![主页联动](docs/screenshots/01-home-initial.jpeg)

高温高湿场景演练后，空调开启至 26℃、风扇进入 2 档：

![演练触发](docs/screenshots/02-run-triggered.jpeg)

执行记录区：已触发规则列出条件快照与设备动作，未满足条件的规则记为未触发：

![执行记录](docs/screenshots/03-records.jpeg)

强制停止进程后重新进入，环境与设备状态从本地 Preferences 完整恢复：

![重启恢复](docs/screenshots/04-recover.jpeg)

## 九、交付说明

- GitHub 仓库地址与个人账号见个人报告基本信息表。
- 界面截图与运行录屏见本仓库“运行截图 / 运行录屏”章节，运行效果与数据恢复对比见个人报告“运行与总结”章节。
