# 测试计划

## 自动化测试（CI 已运行）

| 文件 | 覆盖 |
|---|---|
| `Tests/DateTests.swift` | 日期键解析/格式化、跨年、跨天、闰日、DST 日期序列、跨午夜提醒、问候语边界、时长文本、时段分类 |
| `Tests/ReminderPlannerTests.swift` | 待办任务提醒计划、提前量、完成/关闭提醒/过去时间不调度、纯触发时间辅助 |
| `Tests/BackupServiceTests.swift` | 备份编码/解析、合并计数、重复跳过、设置恢复字段、非法 schema 拒绝 |
| `Tests/DayFlowStoreTests.swift` | JSON Store 读写往返、设置持久化、备份合并去重与设置恢复 |
| `Tests/TaskStatsTests.swift` | 单日统计/完成率/逾期/待办/排序；累计统计 |

运行命令（Mac 或 CI）：

```bash
cd dayflow-native
xcodegen generate
xcrun simctl list devices available
xcodebuild -project DayFlow.xcodeproj -scheme DayFlow \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=<从上一个命令选一个可用 iPhone>' \
  CODE_SIGNING_ALLOWED=NO test
```

GitHub Actions 会自动选第一个可用 iPhone 模拟器；配置见 `.github/workflows/ios-ci.yml`。

本次结果（run 50491040015）：构建 `BUILD SUCCEEDED`；BackupService 2、Date 7、DayFlowStore 2、ReminderPlanner 5、TaskStats 2，共 **18 tests / 0 failures / 0 unexpected**；`TEST SUCCEEDED`。日志：<https://github.com/Rem-00/dayflow-native/actions/runs/50491040015>。

## 手动验收（Mac / 真机，当前未执行）

1. 空库启动：五个页签可打开，无假数据；设置页能创建默认分类。
2. 新增：标题为空时拒绝；填写日期/时间/时长/分类/优先级/备注后保存；重启后仍在。
3. 待办：日期留空 → 待办页可见；补充日期后移到对应日期。
4. 完成/撤销：勾选、取消勾选；失败场景下数据不改。
5. 日期导航：前一天/后一天/回到今天/DatePicker；逾期任务只在今天页出现。
6. 顺延：逾期任务顺延到今天后，不再出现在逾期区。
7. 通知权限：
   - 未询问：首次设置提醒时请求；
   - 允许：测试按钮 5 秒后弹；
   - 拒绝：不反复弹，设置页说明并去系统设置。
8. 关闭提醒/完成/删除/改时间/改提前量：检查对应待发通知被重排或移除（可用 Xcode 调试或重新打开验证没有旧时间弹窗）。
9. 复盘：今天/过去日期保存、再次打开仍在；进度页可写今日复盘。
10. 进度：完成任务后累计与今日进度更新；最近 7 天柱状图合理。
11. 备份：
    - 导出 JSON；修改任务后导入旧备份，确认合并/跳过摘要；
    - 重复导入不新增重复任务；
    - 编辑 JSON 为非法 schema/日期/时间，导入应整体拒绝且现有数据不变；
    - 验证“清空任务与复盘”前二次确认和备份提示。
12. 外观：系统浅色/深色；外观设置切换；
13. 无障碍与布局：最大 Dynamic Type、VoiceOver、44pt 点击区、键盘不挡输入、窄屏、安全区。
14. 真机：iPhone 16 Pro Max / iOS 27.3；后台/锁屏通知；重启 App 后数据与提醒。
15. 免费签名 7 天到期后重签流程（数据先备份）。

## 当前执行状态

- 自动化：已在 GitHub Actions（macos-15）通过；见上。
- 手工/模拟器/真机：未执行。当前开发机 Windows 无 Xcode、无 iOS 模拟器；Windows/WSL 本机 xtool beta 已完成未签名构建，但签名安装需要 Apple ID 登录、USBIPD 和 iPhone。
- 未执行前，不能把具体 UI 行为、通知弹窗、签名和真机安装写成已验证。
