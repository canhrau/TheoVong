import SwiftUI

enum CalendarViewMode: String, CaseIterable {
    case week = "Tuần"
    case month = "Tháng"
    case year = "Năm"
}

struct ScheduleView: View {
    @EnvironmentObject var store: DataStore
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    @State private var viewMode: CalendarViewMode = .week
    @State private var selectedDate: Date = Date()
    @State private var displayedMonth: Date = Date()
    @State private var displayedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var showAddSheet = false
    @State private var editingItem: ScheduleItem? = nil

    private let cal = Calendar.current
    private let weekdays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    private var weekDates: [Date] {
        let start = cal.date(byAdding: .day, value: -2, to: cal.startOfDay(for: selectedDate)) ?? selectedDate
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    private var filteredSchedules: [ScheduleItem] {
        store.schedules
            .filter { $0.occurs(on: selectedDate, calendar: cal) }
            .sorted {
                let c1 = cal.dateComponents([.hour, .minute], from: $0.date)
                let c2 = cal.dateComponents([.hour, .minute], from: $1.date)
                return (c1.hour ?? 0) * 60 + (c1.minute ?? 0) < (c2.hour ?? 0) * 60 + (c2.minute ?? 0)
            }
    }

    private var selectedDayHolidays: [HolidayItem] {
        VietnamHolidayHelper.holidays(on: selectedDate, calendar: cal)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    // View mode segmented control: Tuần | Tháng | Năm
                    Picker("Chế độ xem", selection: $viewMode) {
                        ForEach(CalendarViewMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    switch viewMode {
                    case .week:
                        weekHeaderView
                        selectedDayDetailSection
                    case .month:
                        monthGridView
                        selectedDayDetailSection
                    case .year:
                        yearOverviewView
                    }
                }
                .padding(.top, 6)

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
            .navigationTitle("Lịch trình")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    TopBarButtons(showSearch: $showSearch, showSettings: $showSettings)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                ScheduleEditorSheet(initialDate: selectedDate) { newItem in
                    store.addSchedule(newItem)
                }
            }
            .sheet(item: $editingItem) { item in
                ScheduleEditorSheet(existing: item) { updated in
                    store.updateSchedule(updated)
                }
            }
        }
    }

    // MARK: - Week View Header
    private var weekHeaderView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(weekDates, id: \.self) { day in
                    let isSelected = cal.isDate(day, inSameDayAs: selectedDate)
                    let hasEvent = store.schedules.contains { $0.occurs(on: day, calendar: cal) }
                    let hasHoliday = !VietnamHolidayHelper.holidays(on: day, calendar: cal).isEmpty
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            selectedDate = day
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Text(dayWeekday(day))
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(isSelected ? .black : AppTheme.textSecondary)
                            Text(dayNumber(day))
                                .font(.headline.weight(.bold))
                                .foregroundColor(isSelected ? .black : .white)
                            HStack(spacing: 3) {
                                if hasEvent {
                                    Circle()
                                        .fill(isSelected ? Color.black : AppTheme.accent)
                                        .frame(width: 5, height: 5)
                                }
                                if hasHoliday {
                                    Circle()
                                        .fill(AppTheme.warning)
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .frame(height: 5)
                        }
                        .frame(width: 50, height: 74)
                        .background(isSelected ? AppTheme.accent : AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Month View Grid
    private var monthGridView: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    if let prev = cal.date(byAdding: .month, value: -1, to: displayedMonth) {
                        displayedMonth = prev
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(AppTheme.accent)
                        .padding(6)
                }
                Spacer()
                Text(monthTitle(displayedMonth))
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Spacer()
                Button {
                    if let next = cal.date(byAdding: .month, value: 1, to: displayedMonth) {
                        displayedMonth = next
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundColor(AppTheme.accent)
                        .padding(6)
                }
            }
            .padding(.horizontal, 16)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(weekdays, id: \.self) { wd in
                    Text(wd)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.textSecondary)
                }

                ForEach(monthDays(for: displayedMonth), id: \.self) { cell in
                    if let day = cell.date {
                        let isSelected = cal.isDate(day, inSameDayAs: selectedDate)
                        let isToday = cal.isDateInToday(day)
                        let hasEvent = store.schedules.contains { $0.occurs(on: day, calendar: cal) }
                        let hasHoliday = !VietnamHolidayHelper.holidays(on: day, calendar: cal).isEmpty
                        Button {
                            selectedDate = day
                        } label: {
                            VStack(spacing: 2) {
                                Text(dayNumber(day))
                                    .font(.caption.weight(isSelected || isToday ? .bold : .medium))
                                    .foregroundColor(isSelected ? .black : (isToday ? AppTheme.accent : .white))
                                HStack(spacing: 2) {
                                    if hasEvent {
                                        Circle()
                                            .fill(isSelected ? Color.black : AppTheme.accent)
                                            .frame(width: 4, height: 4)
                                    }
                                    if hasHoliday {
                                        Circle()
                                            .fill(AppTheme.warning)
                                            .frame(width: 4, height: 4)
                                    }
                                }
                                .frame(height: 4)
                            }
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .background(isSelected ? AppTheme.accent : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    } else {
                        Color.clear.frame(height: 34)
                    }
                }
            }
            .padding(12)
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppTheme.border, lineWidth: 1))
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Year Overview Grid
    private var yearOverviewView: some View {
        VStack(spacing: 12) {
            HStack {
                Button { displayedYear -= 1 } label: {
                    Image(systemName: "chevron.left").foregroundColor(AppTheme.accent).padding(8)
                }
                Spacer()
                Text("Năm \(String(displayedYear))")
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                Spacer()
                Button { displayedYear += 1 } label: {
                    Image(systemName: "chevron.right").foregroundColor(AppTheme.accent).padding(8)
                }
            }
            .padding(.horizontal, 16)

            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(1...12, id: \.self) { m in
                        let holidays = VietnamHolidayHelper.holidaysInMonth(year: displayedYear, month: m, calendar: cal)
                        let yearlyEvents = store.schedules.filter {
                            $0.repeatRule == .yearly && cal.component(.month, from: $0.date) == m
                        }
                        let isCurrentMonth = cal.component(.year, from: Date()) == displayedYear && cal.component(.month, from: Date()) == m
                        Button {
                            if let d = cal.date(from: DateComponents(year: displayedYear, month: m, day: 1)) {
                                displayedMonth = d
                                selectedDate = d
                                viewMode = .month
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Tháng \(m)")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(isCurrentMonth ? AppTheme.accent : .white)
                                    Spacer()
                                }
                                if !holidays.isEmpty {
                                    Text("🎌 \(holidays.count) ngày lễ")
                                        .font(.caption2)
                                        .foregroundColor(AppTheme.warning)
                                } else {
                                    Text("Không có lễ")
                                        .font(.caption2)
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                                if !yearlyEvents.isEmpty {
                                    Text("🔁 \(yearlyEvents.count) nhắc năm")
                                        .font(.caption2)
                                        .foregroundColor(AppTheme.accent)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 74, alignment: .topLeading)
                            .darkCard(padding: 12, cornerRadius: 14)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 80)
            }
        }
    }

    // MARK: - Selected Day Holidays & Schedules List
    private var selectedDayDetailSection: some View {
        VStack(spacing: 10) {
            HStack {
                Text(selectedDate.formatted(date: .complete, time: .omitted))
                    .font(.footnote.weight(.medium))
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(1)
                Spacer()
                Button {
                    NotificationManager.shared.sendTestNotification()
                } label: {
                    Label("Thử thông báo", systemImage: "bell.badge.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppTheme.accentMuted)
                        .clipShape(Capsule())
                }
                if !cal.isDateInToday(selectedDate) {
                    Button("Hôm nay") {
                        selectedDate = Date()
                        displayedMonth = Date()
                    }
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.accent)
                }
            }
            .padding(.horizontal, 18)

            // Holiday badges for selected day
            if !selectedDayHolidays.isEmpty {
                VStack(spacing: 6) {
                    ForEach(selectedDayHolidays) { h in
                        HStack(spacing: 8) {
                            Image(systemName: h.isPublicHoliday ? "star.fill" : "sparkles")
                                .foregroundColor(AppTheme.warning)
                                .font(.caption)
                            Text(h.title)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white)
                            Spacer()
                            if h.isPublicHoliday {
                                Text("NGHỈ LỄ")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(AppTheme.warning)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(AppTheme.warning.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(.horizontal, 16)
            }

            if filteredSchedules.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 36))
                        .foregroundColor(AppTheme.accent.opacity(0.75))
                    Text("Chưa có lịch trình ngày này")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("Bấm nút + màu xanh để thêm lịch (có lặp lại) hoặc nhắn Sai vặt.")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    Spacer()
                }
            } else {
                List {
                    ForEach(filteredSchedules) { item in
                        scheduleRow(item)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    store.deleteSchedule(item)
                                } label: {
                                    Label("Xóa", systemImage: "trash")
                                }
                            }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }

    private func scheduleRow(_ item: ScheduleItem) -> some View {
        HStack(spacing: 14) {
            Button {
                var updated = item
                updated.isCompleted.toggle()
                store.updateSchedule(updated)
            } label: {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(item.isCompleted ? AppTheme.accent : AppTheme.textSecondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(item.date.formatted(date: .omitted, time: .shortened))
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.accent)
                    Text("• \(item.category)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    if item.repeatRule != .none {
                        Label(item.repeatRule.rawValue, systemImage: "repeat")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(AppTheme.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.accentMuted)
                            .clipShape(Capsule())
                    }
                    if item.reminderEnabled {
                        Image(systemName: "bell.fill")
                            .font(.caption2)
                            .foregroundColor(AppTheme.accent)
                    }
                }

                Text(item.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(item.isCompleted ? AppTheme.textSecondary : .white)
                    .strikethrough(item.isCompleted)

                if !item.note.isEmpty {
                    Text(item.note)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(2)
                }
            }

            Spacer()

            Button {
                editingItem = item
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .scaleEffect(x: -1, y: 1)
                    .frame(width: 32, height: 32)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .darkCard(padding: 14, cornerRadius: 16)
        .onTapGesture {
            editingItem = item
        }
    }

    // MARK: - Date Helpers
    private struct MonthDayCell: Hashable {
        let id: Int
        let date: Date?
    }

    private func monthDays(for monthDate: Date) -> [MonthDayCell] {
        guard let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: monthDate)),
              let range = cal.range(of: .day, in: .month, for: startOfMonth) else { return [] }
        // Monday = 0 ... Sunday = 6
        let firstWeekday = (cal.component(.weekday, from: startOfMonth) + 5) % 7
        var cells: [MonthDayCell] = []
        for i in 0..<firstWeekday {
            cells.append(MonthDayCell(id: -i - 1, date: nil))
        }
        for day in range {
            let d = cal.date(byAdding: .day, value: day - 1, to: startOfMonth)
            cells.append(MonthDayCell(id: day, date: d))
        }
        return cells
    }

    private func monthTitle(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "'Tháng' M, yyyy"
        return fmt.string(from: date)
    }

    private func dayWeekday(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "EEE"
        return fmt.string(from: date).uppercased()
    }

    private func dayNumber(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "d"
        return fmt.string(from: date)
    }
}

struct ScheduleEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    var existing: ScheduleItem?
    var initialDate: Date = Date()
    var onSave: (ScheduleItem) -> Void

    @State private var title: String = ""
    @State private var note: String = ""
    @State private var date: Date = Date()
    @State private var category: String = "Cá nhân"
    @State private var repeatRule: RepeatRule = .none
    @State private var reminderEnabled: Bool = true
    @State private var reminderMinutes: Int = 15

    private let categories = ["Cá nhân", "Công việc", "Nội dung", "Kỷ niệm", "Sinh nhật", "Sức khỏe"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin lịch trình") {
                    TextField("Tên lịch trình...", text: $title)
                    TextField("Ghi chú thêm (không bắt buộc)", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                    DatePicker("Thời gian", selection: $date)
                    Picker("Lặp lại", selection: $repeatRule) {
                        ForEach(RepeatRule.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Picker("Nhóm", selection: $category) {
                        ForEach(categories, id: \.self) { Text($0) }
                    }
                }

                Section("Thông báo nhắc nhở") {
                    Toggle("Bật nhắc nhở trên iPhone", isOn: $reminderEnabled)
                        .tint(AppTheme.accent)
                    if reminderEnabled {
                        Picker("Nhắc trước", selection: $reminderMinutes) {
                            Text("Đúng giờ").tag(0)
                            Text("5 phút").tag(5)
                            Text("15 phút").tag(15)
                            Text("30 phút").tag(30)
                            Text("1 giờ").tag(60)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle(existing == nil ? "Thêm lịch trình" : "Sửa lịch trình")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                        .foregroundColor(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") {
                        var item = existing ?? ScheduleItem(title: title, date: date)
                        item.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.date = date
                        item.repeatRule = repeatRule
                        item.category = category
                        item.reminderEnabled = reminderEnabled
                        item.reminderMinutesBefore = reminderMinutes
                        onSave(item)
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
                    note = existing.note
                    date = existing.date
                    repeatRule = existing.repeatRule
                    category = existing.category
                    reminderEnabled = existing.reminderEnabled
                    reminderMinutes = existing.reminderMinutesBefore
                } else {
                    date = initialDate
                }
            }
        }
    }
}
