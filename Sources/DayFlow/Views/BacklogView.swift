import SwiftUI

struct BacklogView: View {
    @Environment(DayFlowStore.self) private var store
    @Environment(\.dateProvider) private var dateProvider

    private var allTasks: [TaskItem] { store.tasks }
    @State private var editorRequest: TaskEditorRequest?

    private var backlogTasks: [TaskItem] {
        allTasks
            .filter { $0.isBacklog && !$0.isDone }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority { return lhs.priority < rhs.priority }
                if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    private var totalMinutes: Int {
        backlogTasks.reduce(0) { $0 + max(0, $1.durationMinutes) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if backlogTasks.isEmpty {
                        emptyState
                    } else {
                        Text("\(backlogTasks.count) 件待安排 · 预计 \(DFDate.minutesText(totalMinutes))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        ForEach(backlogTasks, id: \.id) { task in
                            TaskRowView(task: task, onEdit: {
                                editorRequest = TaskEditorRequest(task: task, defaultDate: nil)
                            })
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color.dfBackground.ignoresSafeArea())
            .navigationTitle("待办池")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editorRequest = TaskEditorRequest(task: nil, defaultDate: nil)
                    } label: {
                        Label("记一件事", systemImage: "plus")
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
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundStyle(Color.dfAccent)
            Text("待办池是空的")
                .font(.headline)
            Text("还不确定什么时候做的事，可以先放在这里。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                editorRequest = TaskEditorRequest(task: nil, defaultDate: nil)
            } label: {
                Label("记一件事", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .dfCard()
    }
}
