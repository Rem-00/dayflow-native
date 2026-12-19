import SwiftUI

struct ProgressDayBar: Identifiable {
    let key: String
    let label: String
    let minutes: Int

    var id: String { key }
}

struct CategoryProgress: Identifiable {
    let name: String
    let planned: Int
    let done: Int
    let minutes: Int

    var id: String { name }
}

struct ProgressDashboardView: View {
    @Environment(DayFlowStore.self) private var store
    @Environment(\.dateProvider) private var dateProvider

    private var allTasks: [TaskItem] { store.tasks }
    private var reviews: [DayReview] { store.reviews }
    @State private var showReviewEditor = false

    private var calendar: Calendar { dateProvider.calendar }
    private var todayKey: String { DFDate.key(from: dateProvider.now(), calendar: calendar) }
    private var overall: DayStats { DayFlowStats.overall(allTasks) }
    private var today: DayStats { DayFlowStats.forDate(allTasks, dateKey: todayKey) }

    private var todayReview: DayReview? {
        reviews.first { $0.dateKey == todayKey }
    }

    private var lastSevenDays: [ProgressDayBar] {
        guard let startKey = DFDate.addingDays(-6, to: todayKey, calendar: calendar) else { return [] }
        return DFDate.rangeKeys(days: 7, from: startKey, calendar: calendar).map { key in
            ProgressDayBar(
                key: key,
                label: DFDate.shortDate(key, calendar: calendar),
                minutes: DayFlowStats.forDate(allTasks, dateKey: key).doneMinutes
            )
        }
    }

    private var maxBarMinutes: Int {
        max(1, lastSevenDays.map(\.minutes).max() ?? 1)
    }

    private var categoryProgress: [CategoryProgress] {
        Dictionary(grouping: allTasks) { $0.category.isEmpty ? "未分类" : $0.category }
            .map { name, tasks in
                let doneTasks = tasks.filter(\.isDone)
                return CategoryProgress(
                    name: name,
                    planned: tasks.count,
                    done: doneTasks.count,
                    minutes: doneTasks.reduce(0) { $0 + max(0, $1.durationMinutes) }
                )
            }
            .sorted { lhs, rhs in
                if lhs.planned != rhs.planned { return lhs.planned > rhs.planned }
                return lhs.name < rhs.name
            }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    overallCard
                    todayCard
                    weekCard
                    categoryCard
                    reviewCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color.dfBackground.ignoresSafeArea())
            .navigationTitle("累计进度")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showReviewEditor) {
                ReviewEditorView(dateKey: todayKey)
            }
        }
    }

    private var overallCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("累计")
                .font(.headline)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(overall.completionRate)")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(Color.dfAccent)
                Text("%")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(overall.done) / \(overall.planned) 完成")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(overall.completionRate), total: 100)
                .tint(Color.dfAccent)
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: 10
            ) {
                statTile(title: "已安排", value: "\(overall.planned) 件")
                statTile(title: "已完成", value: "\(overall.done) 件")
                statTile(title: "已投入", value: DFDate.minutesText(overall.doneMinutes))
                statTile(title: "待完成", value: "\(overall.remaining) 件")
            }
        }
        .dfCard()
    }

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("今天")
                    .font(.headline)
                Spacer()
                Text("\(today.done) / \(today.planned) 完成")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(today.completionRate), total: 100)
                .tint(Color.dfAccent)
            Text(today.planned > 0
                 ? "已投入 \(DFDate.minutesText(today.doneMinutes))，还剩 \(today.remaining) 件。"
                 : "今天还没有安排。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .dfCard()
    }

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近 7 天投入")
                .font(.headline)
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(lastSevenDays) { day in
                    VStack(spacing: 4) {
                        Text("\(day.minutes)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(day.minutes > 0 ? Color.dfAccent : Color.secondary.opacity(0.2))
                            .frame(height: max(6, CGFloat(day.minutes) / CGFloat(maxBarMinutes) * 88))
                        Text(day.label)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 126, alignment: .bottom)
        }
        .dfCard()
    }

    private var categoryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("按分类累计")
                .font(.headline)
            if categoryProgress.isEmpty {
                Text("完成一些任务后，这里会按分类显示累计进度。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(categoryProgress) { category in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(category.name)
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(category.done)/\(category.planned) · \(DFDate.minutesText(category.minutes))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        ProgressView(
                            value: Double(category.done),
                            total: Double(max(1, category.planned))
                        )
                        .tint(Color.dfAccent)
                    }
                }
            }
        }
        .dfCard()
    }

    private var reviewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("今日复盘", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Button(todayReview?.note.isEmpty == false ? "编辑" : "写复盘") {
                    showReviewEditor = true
                }
                .font(.subheadline)
            }
            if let review = todayReview, !review.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(review.note)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("睡前花一分钟，把今天收个尾。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .dfCard()
    }

    private func statTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.dfField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
