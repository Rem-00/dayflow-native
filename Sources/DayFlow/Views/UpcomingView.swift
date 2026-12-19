import SwiftUI

struct UpcomingDayGroup: Identifiable {
    let dateKey: String
    let tasks: [TaskItem]

    var id: String { dateKey }
}

struct UpcomingView: View {
    @Environment(DayFlowStore.self) private var store
    @Environment(\.dateProvider) private var dateProvider

    private var allTasks: [TaskItem] { store.tasks }
    @State private var rangeDays = 30
    @State private var editorRequest: TaskEditorRequest?

    private let rangeOptions = [7, 30, 90, 180]
    private var calendar: Calendar { dateProvider.calendar }
    private var todayKey: String { DFDate.key(from: dateProvider.now(), calendar: calendar) }

    private var rangeKeys: [String] {
        DFDate.rangeKeys(days: rangeDays, from: todayKey, calendar: calendar)
    }

    private var groups: [UpcomingDayGroup] {
        let keySet = Set(rangeKeys)
        let matching = allTasks.filter { task in
            guard let date = task.scheduledDate, !date.isEmpty else { return false }
            return keySet.contains(date)
        }
        let grouped = Dictionary(grouping: matching) { $0.scheduledDate ?? "" }
        return grouped.keys.sorted().map { key in
            UpcomingDayGroup(dateKey: key, tasks: DayFlowStats.sortedForDay(grouped[key] ?? []))
        }
    }

    private var totalMinutes: Int {
        groups.flatMap { $0.tasks }.reduce(0) { $0 + max(0, $1.durationMinutes) }
    }

    private var totalCount: Int {
        groups.reduce(0) { $0 + $1.tasks.count }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("时间范围", selection: $rangeDays) {
                        ForEach(rangeOptions, id: \.self) { days in
                            Text(days == 180 ? "半年" : "\(days) 天").tag(days)
                        }
                    }
                    .pickerStyle(.segmented)

                    if groups.isEmpty {
                        emptyState
                    } else {
                        Text("共 \(totalCount) 件 · 预计 \(DFDate.minutesText(totalMinutes))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        ForEach(groups) { group in
                            dayCard(group)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color.dfBackground.ignoresSafeArea())
            .navigationTitle("未来安排")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editorRequest = TaskEditorRequest(task: nil, defaultDate: todayKey)
                    } label: {
                        Label("安排任务", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $editorRequest) { request in
                TaskEditorView(request: request)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar")
                .font(.system(size: 32))
                .foregroundStyle(Color.dfAccent)
            Text("这段时间还没有安排")
                .font(.headline)
            Text("可以提前把重要的事放进未来。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                editorRequest = TaskEditorRequest(task: nil, defaultDate: todayKey)
            } label: {
                Label("安排任务", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .dfCard()
    }

    private func dayCard(_ group: UpcomingDayGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(DFDate.displayDate(group.dateKey, calendar: calendar))
                    .font(.headline)
                Text(DFDate.relativeDayLabel(group.dateKey, todayKey: todayKey, calendar: calendar))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(group.tasks.count) 件")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(group.tasks, id: \.id) { task in
                TaskRowView(task: task, onEdit: {
                    editorRequest = TaskEditorRequest(task: task, defaultDate: group.dateKey)
                })
            }
        }
        .padding(14)
        .background(Color.dfCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
