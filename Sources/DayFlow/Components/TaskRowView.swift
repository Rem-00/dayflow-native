import SwiftUI
import SwiftData

struct TaskRowView: View {
    let task: TaskItem
    var onEdit: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dateProvider) private var dateProvider
    @Environment(NotificationManager.self) private var notifications
    @State private var errorMessage: String?

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Button(action: toggleDone) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isDone ? Color.dfAccent : Color.secondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "取消完成：\(task.title)" : "标记完成：\(task.title)")

            VStack(alignment: .leading, spacing: 5) {
                Text(task.title)
                    .font(.body.weight(.medium))
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? Color.secondary : Color.primary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Text(task.startTime ?? (task.isBacklog ? "待安排" : "全天"))
                    Text(DFDate.minutesText(task.durationMinutes))
                    if task.remindEnabled, task.startTime != nil {
                        Image(systemName: "bell")
                            .accessibilityLabel("已开启提醒")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text(task.category)
                    Text("\(TaskPriority.label(task.priority))优先")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if !task.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(task.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .frame(width: 44, height: 44)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("编辑：\(task.title)")
        }
        .padding(.vertical, 2)
        .dfCard()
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

    private func toggleDone() {
        let now = dateProvider.now()
        let wasDone = task.isDone
        task.status = wasDone ? TaskStatus.pending.rawValue : TaskStatus.done.rawValue
        task.completedAt = wasDone ? nil : now
        task.updatedAt = now

        do {
            try context.save()
        } catch {
            context.rollback()
            errorMessage = "任务状态没有保存：\(error.localizedDescription)"
            return
        }
        notifications.schedule(task: task)
    }
}
