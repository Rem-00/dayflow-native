import SwiftUI
import SwiftData
import UserNotifications

@main
struct DayFlowApp: App {
    private let container: ModelContainer?
    private let startupError: String?
    @State private var notifications = NotificationManager()

    init() {
        do {
            let container = try ModelContainer(
                for: TaskItem.self,
                DayReview.self,
                AppSettings.self,
                migrationPlan: DayFlowMigrationPlan.self
            )
            self.container = container
            self.startupError = nil
        } catch {
            self.container = nil
            self.startupError = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView()
                    .modelContainer(container)
                    .environment(notifications)
            } else {
                StartupErrorView(message: startupError ?? "无法打开本地数据库")
            }
        }
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(NotificationManager.self) private var notifications
    @Environment(\.scenePhase) private var scenePhase
    @Query private var settingsList: [AppSettings]
    @Query private var allTasks: [TaskItem]
    @State private var errorMessage: String?
    @State private var didEnsureSettings = false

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
            ensureSettings()
            notifications.refreshAuthorizationStatus()
            if notifications.isAuthorized {
                notifications.scheduleAll(tasks: allTasks)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            notifications.refreshAuthorizationStatus()
            if notifications.isAuthorized {
                notifications.scheduleAll(tasks: allTasks)
            }
        }
        .onChange(of: notifications.authorizationStatus) { _, _ in
            if notifications.isAuthorized {
                notifications.scheduleAll(tasks: allTasks)
            }
        }
        .alert(
            "数据错误",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { isPresented in
                    if !isPresented { errorMessage = nil }
                }
            )
        ) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var appearance: DFAppearance {
        DFAppearance(rawValue: settingsList.first?.theme ?? "system") ?? .system
    }

    private func ensureSettings() {
        guard !didEnsureSettings else { return }
        didEnsureSettings = true
        guard settingsList.isEmpty else { return }
        let settings = AppSettings()
        context.insert(settings)
        do {
            try context.save()
        } catch {
            context.rollback()
            errorMessage = "无法创建设置：\(error.localizedDescription)"
        }
    }
}

struct StartupErrorView: View {
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.system(size: 42))
                .foregroundStyle(Color.dfAccent)
            Text("本地数据库无法打开")
                .font(.title2.bold())
            Text("日序没有修改或清空任何数据。请尝试重新打开 App；若仍失败，请先导出/备份数据后再处理。")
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
