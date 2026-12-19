import SwiftUI
import SwiftData
import Foundation

struct TaskEditorRequest: Identifiable {
    let id = UUID()
    let task: TaskItem?
    let defaultDate: String?
}

struct TaskDraft {
    var title: String = ""
    var scheduledDate: String?
    var startTime: String?
    var durationMinutes: Int = 45
    var category: String = "学习"
    var priority: Int = 2
    var notes: String = ""
    var remindEnabled: Bool = true
    var remindBefore: Int = 5

    init(task: TaskItem?, defaultDate: String?) {
        if let task {
            title = task.title
            scheduledDate = task.scheduledDate
            startTime = task.startTime
            durationMinutes = task.durationMinutes
            category = task.category
            priority = task.priority
            notes = task.notes
            remindEnabled = task.remindEnabled
            remindBefore = task.remindBefore
        } else {
            scheduledDate = defaultDate
            remindEnabled = defaultDate != nil
        }
    }
}

struct TaskEditorView: View {
    let request: TaskEditorRequest

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.dateProvider) private var dateProvider
    @Environment(NotificationManager.self) private var notifications
    @Query private var settingsList: [AppSettings]

    @State private var draft: TaskDraft
    @State private var dateEnabled: Bool
    @State private var timeEnabled: Bool
    @State private var didApplyDefaults = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirmation = false

    init(request: TaskEditorRequest) {
        self.request = request
        let draft = TaskDraft(task: request.task, defaultDate: request.defaultDate)
        self._draft = State(initialValue: draft)
        self._dateEnabled = State(initialValue: draft.scheduledDate != nil)
        self._timeEnabled = State(initialValue: draft.startTime != nil)
    }

    private var calendar: Calendar { dateProvider.calendar }
    private var isEditing: Bool { request.task != nil }

    private var categoryOptions: [String] {
        var options = settingsList.first?.categories ?? ["学习"]
        if !draft.category.isEmpty, !options.contains(draft.category) {
            options.insert(draft.category, at: 0)
        }
        return options
    }

    private var durationOptions: [Int] {
        var options = [15, 25, 30, 45, 60, 90, 120]
        if !options.contains(draft.durationMinutes) {
            options.append(draft.durationMinutes)
            options.sort()
        }
        return options
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: {
                guard let key = draft.scheduledDate,
                      let date = DFDate.date(fromKey: key, calendar: calendar)
                else { return dateProvider.now() }
                return date
            },
            set: { date in
                draft.scheduledDate = DFDate.key(from: date, calendar: calendar)
            }
        )
    }

    private var timeBinding: Binding<Date> {
        Binding(
            get: {
                let key = draft.scheduledDate ?? DFDate.key(from: dateProvider.now(), calendar: calendar)
                if let value = draft.startTime,
                   let date = DFDate.dateTime(dateKey: key, startTime: value, calendar: calendar) {
                    return date
                }
                return dateProvider.now()
            },
            set: { date in
                draft.startTime = DFDate.timeString(from: date, calendar: calendar)
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("任务") {
                    TextField("标题", text: $draft.title)
                    ZStack(alignment: .topLeading) {
                        if draft.notes.isEmpty {
                            Text("备注（可选）")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 90)
                    }
                }

                Section("安排") {
                    Toggle("安排到某一天", isOn: $dateEnabled)
                        .onChange(of: dateEnabled) { _, enabled in
                            if enabled {
                                if draft.scheduledDate == nil {
                                    draft.scheduledDate = DFDate.key(from: dateProvider.now(), calendar: calendar)
                                }
                            } else {
                                draft.scheduledDate = nil
                                timeEnabled = false
                                draft.startTime = nil
                                draft.remindEnabled = false
                            }
                        }

                    if dateEnabled {
                        DatePicker("日期", selection: dateBinding, displayedComponents: .date)

                        Toggle("设置开始时间", isOn: $timeEnabled)
                            .onChange(of: timeEnabled) { _, enabled in
                                if enabled {
                                    if draft.startTime == nil {
                                        draft.startTime = defaultStartTime()
                                    }
                                } else {
                                    draft.startTime = nil
                                    draft.remindEnabled = false
                                }
                            }

                        if timeEnabled {
                            DatePicker("开始时间", selection: timeBinding, displayedComponents: .hourAndMinute)
                        }
                    }

                    Picker("预计时长", selection: $draft.durationMinutes) {
                        ForEach(durationOptions, id: \.self) { minutes in
                            Text(DFDate.minutesText(minutes)).tag(minutes)
                        }
                    }

                    Picker("分类", selection: $draft.category) {
                        ForEach(categoryOptions, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }

                    Picker("优先级", selection: $draft.priority) {
                        ForEach([1, 2, 3], id: \.self) { value in
                            Text(TaskPriority.label(value)).tag(value)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Toggle("开始前提醒", isOn: $draft.remindEnabled)
                        .disabled(!dateEnabled || !timeEnabled)
                    if dateEnabled, timeEnabled, draft.remindEnabled {
                        Picker("提前", selection: $draft.remindBefore) {
                            ForEach([0, 5, 10, 15, 30, 60], id: \.self) { minutes in
                                Text(minutes == 0 ? "准时" : "\(minutes) 分钟").tag(minutes)
                            }
                        }
                    }
                } header: {
                    Text("提醒")
                } footer: {
                    Text(dateEnabled && timeEnabled
                         ? "提醒由 iPhone 本地通知发送，不需要电脑在线。"
                         : "设置日期和开始时间后，才能按时间提醒。")
                }

                if isEditing {
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("删除任务", systemImage: "trash")
                        }
                        .disabled(isSaving)
                    }
                }
            }
            .navigationTitle(isEditing ? "编辑任务" : "新任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(isSaving)
                }
            }
            .interactiveDismissDisabled(isSaving)
            .onAppear {
                applyDefaultsIfNeeded()
            }
            .confirmationDialog(
                "删除这条任务？",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("删除", role: .destructive) { deleteTask() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("删除后无法恢复，也会移除对应的本地提醒。")
            }
            .alert(
                "无法保存",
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
    }

    private func applyDefaultsIfNeeded() {
        guard !didApplyDefaults else { return }
        if !isEditing, let settings = settingsList.first {
            draft.category = settings.categories.first ?? "学习"
            draft.durationMinutes = settings.defaultDurationMinutes
            draft.remindBefore = settings.defaultRemindBefore
        }
        didApplyDefaults = true
    }

    private func defaultStartTime() -> String {
        let hour = calendar.component(.hour, from: dateProvider.now())
        let nextHour = (hour + 1) % 24
        return String(format: "%02d:00", nextHour)
    }

    private func save() {
        let trimmedTitle = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            errorMessage = "标题不能为空"
            return
        }

        isSaving = true
        let now = dateProvider.now()
        let scheduledDate = dateEnabled ? draft.scheduledDate : nil
        let startTime = dateEnabled && timeEnabled ? draft.startTime : nil
        let reminderEnabled = scheduledDate != nil && startTime != nil && draft.remindEnabled

        if let task = request.task {
            task.title = trimmedTitle
            task.scheduledDate = scheduledDate
            task.startTime = startTime
            task.durationMinutes = max(1, draft.durationMinutes)
            task.category = draft.category
            task.priority = draft.priority
            task.notes = draft.notes
            task.remindEnabled = reminderEnabled
            task.remindBefore = max(0, draft.remindBefore)
            task.updatedAt = now
            persist(task)
        } else {
            let task = TaskItem(
                title: trimmedTitle,
                scheduledDate: scheduledDate,
                startTime: startTime,
                durationMinutes: max(1, draft.durationMinutes),
                category: draft.category,
                priority: draft.priority,
                notes: draft.notes,
                status: TaskStatus.pending.rawValue,
                createdAt: now,
                updatedAt: now,
                completedAt: nil,
                remindEnabled: reminderEnabled,
                remindBefore: max(0, draft.remindBefore)
            )
            context.insert(task)
            persist(task)
        }
    }

    private func persist(_ task: TaskItem) {
        do {
            try context.save()
            notifications.schedule(task: task)
            if task.remindEnabled, !notifications.isAuthorized {
                notifications.requestAuthorizationIfNeeded()
            }
            isSaving = false
            dismiss()
        } catch {
            context.rollback()
            isSaving = false
            errorMessage = "任务没有保存：\(error.localizedDescription)"
        }
    }

    private func deleteTask() {
        guard let task = request.task else { return }
        notifications.cancel(taskID: task.id)
        context.delete(task)
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            errorMessage = "任务没有删除：\(error.localizedDescription)"
        }
    }
}
