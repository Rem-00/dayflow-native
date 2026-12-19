# 变更记录

## 0.1.1 — 2026-12-19（CI 构建与测试验证）

- GitHub Actions（macos-15）run 50461880195：XcodeGen 生成工程、iOS Simulator 构建成功。
- 4 个测试文件、16 个测试全部通过，0 失败。
- 更新 README、验收清单、验证记录和交接文档；真机安装、UI 手工验收与通知实测仍未验证。

## 0.1.0 — 2026-12-19（源码基线）

- 新建独立原生工程 `dayflow-native/`，不改动原 Web/PWA 版。
- 增加 SwiftUI 五页签：今天、未来、待办、进度、设置。
- 使用 SwiftData V1（TaskItem、DayReview、AppSettings）与版本化迁移计划。
- 本地通知：提前量、跨午夜触发、完成/删除/关闭取消、最近 60 条限制、授权状态与测试提醒。
- 日终复盘、累计进度、最近 7 天投入图。
- JSON 导出/导入（校验、合并预览、设置恢复、失败回滚）与清空二次确认。
- 生成 iOS AppIcon 10 个尺寸；添加 project.yml、GitHub Actions macOS CI、4 组单元测试和构建/测试/已知问题文档。
- 初始基线：当时无 Mac/Apple 账号，尚未编译、测试或真机安装；PWA 数据迁移、搜索、周负荷图未实现。分类累计条后续已加入。
