import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dateProvider) private var dateProvider
    @Environment(NotificationManager.self) private var notifications
    @Query private var allTasks: [TaskItem]
    @Query private var reviews: [DayReview]
    @State private var selectedDayKey: String?
    @State private var editorRequest: TaskEditorRequest?
    @State private var showReviewEditor = false
    @State private var showOverdue = false
    @State private var errorMessage: String?

    private var calendar: Calendar { dateProvider.calendar }
    private var todayKey: String { DFDate.key(from: dateProvider.now(), calendar: calendar) }
    private var selectedKey: String { selectedDayKey ?? todayKey }
    private var isToday: Bool { selectedKey == todayKey }
    private var isFuture: Bool { selectedKey > todayKey }

    private var dayTasks: [TaskItem] {
        DayFlowStats.sortedForDay(allTasks.filter { $0.scheduledDate == selectedKey })
    }

    private var overdueTasks: [TaskItem] {
        allTasks
            .filter { $0.isOverdue(todayKey: todayKey) }
            .sorted { lhs, rhs in
                let leftDate = lhs.scheduledDate ?? ""
                let rightDate = rhs.scheduledDate ?? ""
                if leftDate != rightDate { return leftDate < rightDate }
                return (lhs.startTime ?? "99:99") < (rhs.startTime ?? "99:99")
            }
    }

    private var stats: DayStats {
        DayFlowStats.forDate(allTasks, dateKey: selectedKey)
    }

    private var groups: [DayTaskGroup] {
        let grouped = Dictionary(grouping: dayTasks) { DFDate.period(for: $0.startTime) }
        return TaskPeriod.allCases.compactMap { period in
            guard let tasks = grouped[period], !tasks.isEmpty else { return nil }
            return DayTaskGroup(period: period, tasks: tasks)
        }
    }

    private var selectedReview: DayReview? {
        reviews.first { $0.dateKey == selectedKey }
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: {
                DFDate.date(fromKey: selectedKey, calendar: calendar) ?? dateProvider.now()
            },
            set: { date in
                selectedDayKey = DFDate.key(from: date, calendar: calendar)
            }
        )
    }

    private var pageTitle: String {
        if isToday { return "今天" }
        return DFDate.displayDate(selectedKey, calendar: calendar)
    }

    private var headline: String {
        if isToday { return DFDate.greeting(now: dateProvider.now(), calendar: calendar) }
        return isFuture ? "提前安排" : "回看这一天"
    }

    private var summary: String {
        guard stats.planned > 0 else { return "还没有安排。写下一件想做的事。" }
        let first = stats.remaining > 0
            ? "还有 \(stats.remaining) 件没完成"
            : "这一天的安排都完成了"
        return "\(first) · 已投入 \(DFDate.minutesText(stats.doneMinutes))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    dateNavigation
                    headlineBlock

                    if isToday, !overdueTasks.isEmpty {
                        overdueCard
                    }

                    taskSection

                    if !isFuture {
                        reviewCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color.dfBackground.ignoresSafeArea())
            .navigationTitle(pageTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editorRequest = TaskEditorRequest(task: nil, defaultDate: selectedKey)
                    } label: {
                        Label("添加任务", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $editorRequest) { request in
                TaskEditorView(request: request)
            }
            .sheet(isPresented: $showReviewEditor) {
                ReviewEditorView(dateKey: selectedKey)
            }
            .alert(
                "保存失败",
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

    private var dateNavigation: some View {
        HStack(spacing: 8) {
            Button {
                moveDay(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("前一天")

            DatePicker("", selection: dateBinding, displayedComponents: .date)
                .labelsHidden()
                .accessibilityLabel("选择日期")

            Button {
                moveDay(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("后一天")

            Spacer()

            if !isToday {
                Button("回到今天") {
                    selectedDayKey = nil
                }
                .font(.subheadline)
            }
        }
    }

    private var headlineBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(headline)
                .font(.largeTitle.bold())
            Text(summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var overdueCard: some View {
        DisclosureGroup(isExpanded: $showOverdue) {
            VStack(spacing: 10) {
                ForEach(overdueTasks, id: \.id) { task in
                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(task.title)
                                .font(.subheadline.weight(.medium))
                            Text(task.scheduledDate.map { DFDate.displayDate($0, calendar: calendar) } ?? "未定日期")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Button("顺延到今天") {
                            carry(task: task)
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(.top, 8)
        } label: {
            Label("\(overdueTasks.count) 件逾期未完成", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
        }
        .dfCard()
    }

    private var taskSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("任务")
                    .font(.headline)
                Text("\(stats.done) / \(stats.planned) 完成")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }

            if dayTasks.isEmpty {
                emptyTasks
            } else {
                ForEach(groups) { group in
                    taskGroup(group.tasks, period: group.period)
                }
            }
        }
    }

    private var emptyTasks: some View {
        VStack(spacing: 12) {
            Image(systemName: "sun.max")
                .font(.system(size: 30))
                .foregroundStyle(Color.dfAccent)
            Text(isToday ? "今天还是一张白纸" : "这一天还没有安排")
                .font(.headline)
            Text("先写下最重要的一件。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                editorRequest = TaskEditorRequest(task: nil, defaultDate: selectedKey)
            } label: {
                Label("添加第一件事", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .dfCard()
    }

    private func taskGroup(_ tasks: [TaskItem], period: TaskPeriod) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(period.rawValue)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(DFDate.minutesText(tasks.reduce(0) { $0 + max(0, $1.durationMinutes) }))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(tasks, id: \.id) { task in
                TaskRowView(task: task, onEdit: {
                    editorRequest = TaskEditorRequest(task: task, defaultDate: selectedKey)
                })
            }
        }
    }

    private var reviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("日终复盘", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Button(selectedReview?.note.isEmpty == false ? "编辑复盘" : "写复盘") {
                    showReviewEditor = true
                }
                .font(.subheadline)
            }
            if let review = selectedReview, !review.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(review.note)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("把做完的和没做完的放在一起看看，给这一天收个尾。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .dfCard()
    }

    private func moveDay(by offset: Int) {
        guard let next = DFDate.addingDays(offset, to: selectedKey, calendar: calendar) else { return }
        selectedDayKey = next
    }

    private func carry(task: TaskItem) {
        task.scheduledDate = todayKey
        task.updatedAt = dateProvider.now()
        do {
            try context.save()
        } catch {
            context.rollback()
            errorMessage = "顺延失败：\(error.localizedDescription)"
            return
        }
        notifications.schedule(task: task)
    }
}

struct ReviewEditorView: View {
    let dateKey: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.dateProvider) private var dateProvider
    @Query private var reviews: [DayReview]
    @State private var note = ""
    @State private var didLoad = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(DFDate.displayDate(dateKey, calendar: dateProvider.calendar))
                        .foregroundStyle(.secondary)
                    TextEditor(text: $note)
                        .frame(minHeight: 160)
                        .overlay(alignment: .topLeading) {
                            if note.isEmpty {
                                Text("今天做了什么、哪里卡住了、明天先做哪一件……")
                                    .font(.subheadline)
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                                    .allowsHitTesting(false)
                            }
                        }
                } header: {
                    Text("这一天")
                }
            }
            .navigationTitle("日终复盘")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                }
            }
            .onAppear {
                guard !didLoad else { return }
                note = reviews.first { $0.dateKey == dateKey }?.note ?? ""
                didLoad = true
            }
            .alert(
                "保存失败",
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

    private func save() {
        let existing = reviews.first { $0.dateKey == dateKey }
        if let existing {
            existing.note = note
            existing.updatedAt = dateProvider.now()
        } else {
            context.insert(DayReview(dateKey: dateKey, note: note, updatedAt: dateProvider.now()))
        }
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            errorMessage = "复盘没有保存：\(error.localizedDescription)"
        }
    }
}
