import SwiftUI
import UserNotifications

@main
struct DayFlowApp: App {
    @State private var store = DayFlowStore()
    @State private var notifications = NotificationManager()

    var body: some Scene {
        WindowGroup {
            if let loadError = store.loadError {
                StartupErrorView(message: loadError)
            } else {
                RootView()
                    .environment(store)
                    .environment(notifications)
            }
        }
    }
}

struct RootView: View {
    @Environment(DayFlowStore.self) private var store
    @Environment(NotificationManager.self) private var notifications
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("今天", systemImage: "sun.max.fill") }
            UpcomingView()
                .tabItem { Label("未来", systemImage: "calendar") }
            BacklogView()
                .tabItem { Label("待办", systemImage: "tray") }
            ProgressDashboardView()
                .tabItem { Label("进度", systemImage: "chart.bar.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
        .tint(Color.dfAccent)
        .preferredColorScheme(appearance.colorScheme)
        .onAppear {
            notifications.refreshAuthorizationStatus()
            if notifications.isAuthorized {
                notifications.scheduleAll(tasks: store.tasks)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            notifications.refreshAuthorizationStatus()
            if notifications.isAuthorized {
                notifications.scheduleAll(tasks: store.tasks)
            }
        }
        .onChange(of: notifications.authorizationStatus) { _, _ in
            if notifications.isAuthorized {
                notifications.scheduleAll(tasks: store.tasks)
            }
        }
    }

    private var appearance: DFAppearance {
        DFAppearance(rawValue: store.settings.theme) ?? .system
    }
}

struct StartupErrorView: View {
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.system(size: 42))
                .foregroundStyle(Color.dfAccent)
            Text("本地数据无法打开")
                .font(.title2.bold())
            Text("日序没有修改或清空任何数据。请尝试重新打开 App；如果仍无法打开，请先保留原始备份文件再处理。")
                .foregroundStyle(.secondary)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.dfBackground.ignoresSafeArea())
    }
}
