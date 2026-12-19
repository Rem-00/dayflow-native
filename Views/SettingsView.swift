import SwiftUI
import SwiftData
import Foundation
import UserNotifications
import UniformTypeIdentifiers
import UIKit

struct SettingsAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dateProvider) private var dateProvider
    @Environment(\.openURL) private var openURL
    @Environment(NotificationManager.self) private var notifications
    @Query private var settingsList: [AppSettings]
    @Query private var allTasks: [TaskItem]
    @Query private var reviews: [DayReview]

    @State private var categoriesText = ""
    @State private var didLoadCategories = false
    @State private var showExporter = false
    @State private var exportDocument: DayFlowDocument?
    @State private var showImporter = false
    @State private var preparedImport: PreparedImport?
    @State private var showImportConfirmation = false
    @State private var showClearConfirmation = false
    @State private var alertInfo: SettingsAlert?

    var body: some View {
        NavigationStack {
            Form {
                notificationSection
                categoriesSection
                appearanceSection
                dataSection
                aboutSection
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if !didLoadCategories {
                    categoriesText = settingsList.first?.categoriesText ?? "学习,课程,实验,生活,其他"
                    didLoadCategories = true
                }
            }
            .onChange(of: settingsList.first?.categoriesText) { _, newValue in
                if let newValue {
                    categoriesText = newValue
                }
            }
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: backupFilename()
            ) { result in
                switch result {
                case .success:
                    presentAlert("导出完成", "备份文件已生成，请妥善保存。")
                case .failure(let error):
                    if (error as NSError).code != NSUserCancelledError {
                        presentAlert("导出失败", error.localizedDescription)
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json]
            ) { result in
                handleImportResult(result)
            }
            .confirmationDialog(
                "确认导入？",
                isPresented: $showImportConfirmation,
                titleVisibility: .visible
            ) {
                Button("合并并恢复设置") {
                    applyImport()
                }
                Button("取消", role: .cancel) {
                    preparedImport = nil
                }
            } message: {
                Text(preparedImport?.summary.message ?? "")
            }
            .alert(item: $alertInfo) { info in
                Alert(
                    title: Text(info.title),
                    message: Text(info.message),
                    dismissButton: .default(Text("好"))
                )
            }
        }
    }

    private var notificationSection: some View {
        Section {
            HStack {
                Text("本地通知")
                Spacer()
                Text(notifications.authorizationLabel)
                    .foregroundStyle(notifications.isAuthorized ? Color.dfAccent : Color.secondary)
            }

            if notifications.authorizationStatus == .notDetermined {
                Button("允许本地通知") {
                    notifications.requestAuthorizationIfNeeded()
                }
            } else if notifications.authorizationStatus == .denied {
                Text("通知已被系统关闭，任务提醒不会弹出。可以在系统设置里重新开启。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button("去系统设置") {
                    openSystemSettings()
                }
            } else {
                Button("发送测试提醒") {
                    notifications.sendTest()
                    presentAlert("测试提醒", "如果通知权限正常，测试提醒会在 5 秒后弹出。")
                }
            }

            if let error = notifications.lastNotificationError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        } header: {
            Text("提醒")
        } footer: {
            Text("提醒由 iPhone 本地通知发送；只有待完成且开启提醒的任务会被调度，不需要电脑在线。")
        }
    }

    private var categoriesSection: some View {
        Section {
            TextField("用逗号分隔，例如：学习, 课程, 实验, 生活, 其他", text: $categoriesText)
                .textInputAutocapitalization(.never)
            Button("保存分类") {
                saveCategories()
            }
        } header: {
            Text("分类")
        } footer: {
            Text("现有任务里的分类不会被自动改写；修改只影响之后的选择。")
        }
    }

    private var appearanceSection: some View {
        Section("外观") {
            Picker("外观", selection: themeBinding) {
                ForEach(DFAppearance.allCases) { appearance in
                    Text(appearance.label).tag(appearance.rawValue)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var dataSection: some View {
        Section {
            Button {
                prepareExport()
            } label: {
                Label("导出 JSON 备份", systemImage: "square.and.arrow.up")
            }
            Button {
                showImporter = true
            } label: {
                Label("导入 JSON 备份", systemImage: "square.and.arrow.down")
            }
            Button(role: .destructive) {
                showClearConfirmation = true
            } label: {
                Label("清空所有任务与复盘", systemImage: "trash")
            }
            .confirmationDialog(
                "清空所有任务与复盘？",
                isPresented: $showClearConfirmation,
                titleVisibility: .visible
            ) {
                Button("清空所有任务与复盘", role: .destructive) {
                    clearAllData()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("此操作不可恢复。建议先导出 JSON 备份；设置会保留。")
            }
            Text("当前共 \(allTasks.count) 条任务、\(reviews.count) 条复盘。所有数据只保存在本机，不发起任何网络请求。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        } header: {
            Text("数据")
        } footer: {
            Text("导入采用合并策略：已有 UUID 的任务和已有日期的复盘会跳过；备份中的外观、分类和默认时长设置会恢复。导入前先校验并确认，失败不会改动现有数据。")
        }
    }

    private var aboutSection: some View {
        Section("关于") {
            HStack {
                Text("版本")
                Spacer()
                Text("1.0.0 (1)")
                    .foregroundStyle(.secondary)
            }
            Text("日序原生版 · 个人使用 · 仅本机")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var themeBinding: Binding<String> {
        Binding(
            get: { settingsList.first?.theme ?? "system" },
            set: { newValue in
                guard let settings = settingsList.first else { return }
                settings.theme = newValue
                settings.updatedAt = dateProvider.now()
                saveSettings(settings, failure: "外观设置没有保存")
            }
        )
    }

    private func saveCategories() {
        guard let settings = settingsList.first else {
            presentAlert("保存失败", "设置数据尚未准备好，请重新打开 App。")
            return
        }

        let separators = CharacterSet(charactersIn: ",，、\n")
        var seen = Set<String>()
        var result: [String] = []
        for raw in categoriesText.components(separatedBy: separators) {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(trimmed).inserted else { continue }
            result.append(trimmed)
        }
        guard !result.isEmpty else {
            presentAlert("保存失败", "至少保留一个分类。")
            return
        }

        settings.categoriesText = result.joined(separator: ", ")
        settings.updatedAt = dateProvider.now()
        if saveSettings(settings, failure: "分类没有保存") {
            categoriesText = settings.categoriesText
        }
    }

    @discardableResult
    private func saveSettings(_ settings: AppSettings, failure: String) -> Bool {
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            presentAlert(failure, error.localizedDescription)
            return false
        }
    }

    private func prepareExport() {
        do {
            let data = try BackupService.makeData(
                tasks: allTasks,
                reviews: reviews,
                settings: settingsList.first,
                exportedAt: dateProvider.now()
            )
            exportDocument = DayFlowDocument(data: data)
            showExporter = true
        } catch {
            presentAlert("导出失败", error.localizedDescription)
        }
    }

    private func handleImportResult(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            if (error as NSError).code != NSUserCancelledError {
                presentAlert("导入失败", error.localizedDescription)
            }
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                let prepared = try BackupService.prepareImport(
                    data: data,
                    existingTaskIDs: Set(allTasks.map { $0.id }),
                    existingReviewKeys: Set(reviews.map { $0.dateKey }),
                    calendar: dateProvider.calendar
                )
                preparedImport = prepared
                showImportConfirmation = true
            } catch {
                presentAlert("无法导入", error.localizedDescription)
            }
        }
    }

    private func applyImport() {
        guard let prepared = preparedImport else { return }
        do {
            let summary = try BackupService.apply(prepared.envelope, in: context)
            let importedTasks = try context.fetch(FetchDescriptor<TaskItem>())
            notifications.scheduleAll(tasks: importedTasks)
            if importedTasks.contains(where: { $0.remindEnabled && $0.startTime != nil && !$0.isDone }) {
                notifications.requestAuthorizationIfNeeded()
            }
            preparedImport = nil
            presentAlert(
                "导入完成",
                "新增 \(summary.newTasks) 条任务、\(summary.newReviews) 条复盘。"
                    + "跳过已有或重复的任务 \(summary.skippedTasks) 条、复盘 \(summary.skippedReviews) 条。"
            )
        } catch {
            preparedImport = nil
            presentAlert("导入失败", error.localizedDescription)
        }
    }

    private func clearAllData() {
        do {
            let existingTasks = try context.fetch(FetchDescriptor<TaskItem>())
            let existingReviews = try context.fetch(FetchDescriptor<DayReview>())
            for task in existingTasks { context.delete(task) }
            for review in existingReviews { context.delete(review) }
            do {
                try context.save()
                notifications.cancelAll()
                presentAlert("已清空", "任务与复盘已删除，设置保留。")
            } catch {
                context.rollback()
                presentAlert("清空失败", error.localizedDescription)
            }
        } catch {
            presentAlert("清空失败", error.localizedDescription)
        }
    }

    private func backupFilename() -> String {
        let formatter = DateFormatter()
        formatter.calendar = dateProvider.calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = dateProvider.calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return "dayflow-backup-\(formatter.string(from: dateProvider.now())).json"
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    private func presentAlert(_ title: String, _ message: String) {
        alertInfo = SettingsAlert(title: title, message: message)
    }
}
