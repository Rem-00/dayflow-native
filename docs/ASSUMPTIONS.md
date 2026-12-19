# 假设与口径

1. 仅个人使用；不账号、不分享、不上架；所有功能离线可用。
2. 仅 iPhone；目标设备 iPhone 16 Pro Max、iOS 27.3；部署目标 iOS 18.0（低于设备系统，以便未来系统更新仍可用）。
3. 不迁入网页版的远程访问、Bark、Windows/浏览器通知；手机提醒只走 iOS 本地通知。
4. 不使用云同步、iCloud 同步、后端、第三方 SDK、网络请求。
5. 任务数量为个人规模（几百到几千条）；列表直接筛选，未做分页。
6. 日期键使用公历 + 当前时区，locale 固定 `en_US_POSIX`；第一版不支持重复任务规则。
7. `status` 是任务完成状态的唯一持久真值；完成率、剩余数、逾期均为计算值。
8. 现有 PWA 数据不自动导入；迁移需要真实导出样本，列为 P1。
9. 项目默认用 XcodeGen 生成 Xcode 工程，部署目标 18.0；需要 Xcode 16 或更高的稳定版（含 iOS 18 SDK）。若实际 Mac 的 Xcode 更旧，应先升级或调整部署目标/API，不硬写。
10. 当前开发机 Windows 不能运行 iOS 模拟器；已通过 GitHub Actions 完成模拟器编译和 18 个单元测试，WSL xtool 2.0 beta 也完成未签名构建。真机签名安装、通知实测和 UI 手工验收仍需 USBIPD、Apple ID 登录和 iPhone。
11. App 图标使用项目内重新生成的日序蓝色“序”图标，非占位图；后续用户可替换。
12. 备份导入采用“合并 + 设置恢复”；已有 UUID 任务与已有日期复盘跳过，不覆盖当前数据。
13. 数据持久化使用本地 JSON Store（Codable），不使用 SwiftData/Core Data；原因是 Linux 版 xtool 不支持 SwiftData 专有宏。内部存储版本与备份 schema 版本独立。
