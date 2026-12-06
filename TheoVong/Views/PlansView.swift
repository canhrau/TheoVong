import SwiftUI

struct PlansView: View {
    @EnvironmentObject var store: DataStore
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    @State private var filterType: PlanType? = nil
    @State private var showAddSheet = false
    @State private var editingPlan: PlanNote? = nil

    private var sortedPlans: [PlanNote] {
        store.plans
            .filter { filterType == nil || $0.type == filterType }
            .sorted {
                if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
                return $0.updatedAt > $1.updatedAt
            }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    // Filter pills
                    HStack(spacing: 8) {
                        filterPill(title: "Tất cả", isSelected: filterType == nil) { filterType = nil }
                        filterPill(title: "Kế hoạch", isSelected: filterType == .plan) { filterType = .plan }
                        filterPill(title: "Ghi chú", isSelected: filterType == .note) { filterType = .note }
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    if sortedPlans.isEmpty {
                        VStack(spacing: 12) {
                            Spacer()
                            Image(systemName: "checklist")
                                .font(.system(size: 40))
                                .foregroundColor(AppTheme.accent.opacity(0.75))
                            Text("Chưa có kế hoạch hay ghi chú nào")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Tạo kế hoạch dạng checklist để theo dõi tiến độ từng bước.")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 36)
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(sortedPlans) { plan in
                                planCard(plan)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            store.deletePlan(plan)
                                        } label: {
                                            Label("Xóa", systemImage: "trash")
                                        }
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button {
                                            var updated = plan
                                            updated.isPinned.toggle()
                                            store.updatePlan(updated)
                                        } label: {
                                            Label(plan.isPinned ? "Bỏ ghim" : "Ghim", systemImage: "pin.fill")
                                        }
                                        .tint(AppTheme.accent)
                                    }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
                .padding(.top, 8)

                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.black)
                        .frame(width: 56, height: 56)
                        .background(AppTheme.accent)
                        .clipShape(Circle())
                        .shadow(color: AppTheme.accent.opacity(0.35), radius: 10, y: 4)
                }
                .padding(20)
            }
            .navigationTitle("Kế hoạch")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    TopBarButtons(showSearch: $showSearch, showSettings: $showSettings)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                PlanEditorSheet { newPlan in
                    store.addPlan(newPlan)
                }
            }
            .sheet(item: $editingPlan) { plan in
                PlanEditorSheet(existing: plan) { updated in
                    store.updatePlan(updated)
                }
            }
        }
    }

    private func filterPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(isSelected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AppTheme.accent : AppTheme.surface)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(isSelected ? Color.clear : AppTheme.border, lineWidth: 1))
        }
    }

    private func planCard(_ plan: PlanNote) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(plan.type.rawValue.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundColor(AppTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppTheme.accentMuted)
                    .clipShape(Capsule())

                if plan.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption2)
                        .foregroundColor(AppTheme.accent)
                }
                Spacer()
                if !plan.checklist.isEmpty {
                    Text("\(Int(plan.progress * 100))%")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.accent)
                }
                Button {
                    editingPlan = plan
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .scaleEffect(x: -1, y: 1)
                        .frame(width: 30, height: 30)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Text(plan.title)
                .font(.headline)
                .foregroundColor(.white)

            if !plan.content.isEmpty {
                Text(plan.content)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(3)
            }

            if !plan.checklist.isEmpty {
                ProgressView(value: plan.progress)
                    .tint(AppTheme.accent)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(plan.checklist.prefix(5)) { task in
                        Button {
                            var updated = plan
                            if let i = updated.checklist.firstIndex(where: { $0.id == task.id }) {
                                updated.checklist[i].isDone.toggle()
                                store.updatePlan(updated)
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(task.isDone ? AppTheme.accent : AppTheme.textSecondary)
                                Text(task.title)
                                    .font(.subheadline)
                                    .foregroundColor(task.isDone ? AppTheme.textSecondary : .white)
                                    .strikethrough(task.isDone)
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    if plan.checklist.count > 5 {
                        Text("+ \(plan.checklist.count - 5) đầu việc nữa...")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding(.top, 2)
            }
        }
        .darkCard(padding: 15, cornerRadius: 16)
        .onTapGesture {
            editingPlan = plan
        }
    }
}

struct PlanEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    var existing: PlanNote?
    var onSave: (PlanNote) -> Void

    @State private var title: String = ""
    @State private var content: String = ""
    @State private var type: PlanType = .plan
    @State private var isPinned: Bool = false
    @State private var checklist: [ChecklistItem] = []
    @State private var newTaskTitle: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin chung") {
                    Picker("Loại", selection: $type) {
                        ForEach(PlanType.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)

                    TextField("Tiêu đề...", text: $title)
                    TextField("Mô tả hoặc nội dung ghi chú...", text: $content, axis: .vertical)
                        .lineLimit(3...6)
                    Toggle("Ghim lên đầu", isOn: $isPinned)
                        .tint(AppTheme.accent)
                }

                Section("Danh sách việc cần làm (To-Do)") {
                    HStack {
                        TextField("Thêm đầu việc mới...", text: $newTaskTitle)
                        Button {
                            let clean = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !clean.isEmpty else { return }
                            checklist.append(ChecklistItem(title: clean))
                            newTaskTitle = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundColor(AppTheme.accent)
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach($checklist) { $item in
                        HStack {
                            Button {
                                item.isDone.toggle()
                            } label: {
                                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(item.isDone ? AppTheme.accent : AppTheme.textSecondary)
                            }
                            .buttonStyle(.plain)
                            TextField("Việc cần làm", text: $item.title)
                        }
                    }
                    .onDelete { offsets in
                        checklist.remove(atOffsets: offsets)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle(existing == nil ? "Tạo kế hoạch" : "Sửa kế hoạch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                        .foregroundColor(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") {
                        var plan = existing ?? PlanNote(title: title)
                        plan.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        plan.content = content.trimmingCharacters(in: .whitespacesAndNewlines)
                        plan.type = type
                        plan.isPinned = isPinned
                        plan.checklist = checklist
                        onSave(plan)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.accent)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let existing = existing {
                    title = existing.title
                    content = existing.content
                    type = existing.type
                    isPinned = existing.isPinned
                    checklist = existing.checklist
                }
            }
        }
    }
}
