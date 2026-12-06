import SwiftUI

struct GlobalSearchView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Binding var selectedTab: MainTab

    @State private var query: String = ""

    private var q: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var matchedSchedules: [ScheduleItem] {
        guard !q.isEmpty else { return [] }
        return store.schedules.filter {
            $0.title.lowercased().contains(q) || $0.note.lowercased().contains(q) || $0.category.lowercased().contains(q)
        }
    }

    private var matchedPlans: [PlanNote] {
        guard !q.isEmpty else { return [] }
        return store.plans.filter {
            $0.title.lowercased().contains(q) ||
            $0.content.lowercased().contains(q) ||
            $0.checklist.contains { $0.title.lowercased().contains(q) }
        }
    }

    private var matchedVideos: [VideoIdea] {
        guard !q.isEmpty else { return [] }
        return store.videoIdeas.filter {
            $0.title.lowercased().contains(q) ||
            $0.hook.lowercased().contains(q) ||
            $0.script.lowercased().contains(q) ||
            $0.platform.rawValue.lowercased().contains(q)
        }
    }

    private var matchedSocials: [SocialAccount] {
        guard !q.isEmpty else { return [] }
        return store.socialAccounts.filter {
            $0.displayName.lowercased().contains(q) ||
            $0.username.lowercased().contains(q) ||
            $0.platform.rawValue.lowercased().contains(q) ||
            $0.note.lowercased().contains(q)
        }
    }

    private var hasNoResults: Bool {
        !q.isEmpty && matchedSchedules.isEmpty && matchedPlans.isEmpty && matchedVideos.isEmpty && matchedSocials.isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(AppTheme.accent)
                        TextField("Tìm lịch trình, kế hoạch, ý tưởng, tài khoản...", text: $query)
                            .foregroundColor(.white)
                            .autocorrectionDisabled()
                        if !query.isEmpty {
                            Button {
                                query = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                    }
                    .padding(12)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    if q.isEmpty {
                        VStack(spacing: 12) {
                            Spacer()
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 38))
                                .foregroundColor(AppTheme.accent.opacity(0.7))
                            Text("Tìm kiếm nhanh toàn bộ Theo Vong")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Gõ từ khóa để tìm xuyên suốt Lịch trình, Kế hoạch, Ý tưởng Video và Tài khoản MXH.")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            Spacer()
                        }
                    } else if hasNoResults {
                        VStack(spacing: 10) {
                            Spacer()
                            Image(systemName: "tray")
                                .font(.system(size: 34))
                                .foregroundColor(AppTheme.textSecondary)
                            Text("Không tìm thấy \"\(query)\"")
                                .font(.headline)
                                .foregroundColor(.white)
                            Spacer()
                        }
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 18) {
                                if !matchedSchedules.isEmpty {
                                    sectionHeader("Lịch trình (\(matchedSchedules.count))", icon: "calendar")
                                    ForEach(matchedSchedules) { item in
                                        Button {
                                            selectedTab = .schedule
                                            dismiss()
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(item.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundColor(.white)
                                                    Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                                        .font(.caption)
                                                        .foregroundColor(AppTheme.accent)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right")
                                                    .font(.caption)
                                                    .foregroundColor(AppTheme.textSecondary)
                                            }
                                            .darkCard(padding: 12, cornerRadius: 12)
                                        }
                                    }
                                }

                                if !matchedPlans.isEmpty {
                                    sectionHeader("Kế hoạch & Ghi chú (\(matchedPlans.count))", icon: "checklist")
                                    ForEach(matchedPlans) { plan in
                                        Button {
                                            selectedTab = .plans
                                            dismiss()
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(plan.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundColor(.white)
                                                    Text(plan.type.rawValue)
                                                        .font(.caption)
                                                        .foregroundColor(AppTheme.textSecondary)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right")
                                                    .font(.caption)
                                                    .foregroundColor(AppTheme.textSecondary)
                                            }
                                            .darkCard(padding: 12, cornerRadius: 12)
                                        }
                                    }
                                }

                                if !matchedVideos.isEmpty {
                                    sectionHeader("Media & Ý tưởng (\(matchedVideos.count))", icon: "play.square.stack.fill")
                                    ForEach(matchedVideos) { idea in
                                        Button {
                                            selectedTab = .videos
                                            dismiss()
                                        } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(idea.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundColor(.white)
                                                    Text("\(idea.platform.rawValue) • \(idea.status.rawValue)")
                                                        .font(.caption)
                                                        .foregroundColor(AppTheme.accent)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right")
                                                    .font(.caption)
                                                    .foregroundColor(AppTheme.textSecondary)
                                            }
                                            .darkCard(padding: 12, cornerRadius: 12)
                                        }
                                    }
                                }

                                if !matchedSocials.isEmpty {
                                    sectionHeader("Tài khoản MXH (\(matchedSocials.count))", icon: "at.circle.fill")
                                    ForEach(matchedSocials) { acc in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(acc.displayName)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundColor(.white)
                                                Text("\(acc.platform.rawValue) • \(acc.username)")
                                                    .font(.caption)
                                                    .foregroundColor(AppTheme.textSecondary)
                                            }
                                            Spacer()
                                            if let url = acc.resolvedURL {
                                                Button {
                                                    openURL(url)
                                                } label: {
                                                    Text("Mở")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundColor(.black)
                                                        .padding(.horizontal, 12)
                                                        .padding(.vertical, 6)
                                                        .background(AppTheme.accent)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                        }
                                        .darkCard(padding: 12, cornerRadius: 12)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                        }
                    }
                }
            }
            .navigationTitle("Tìm kiếm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.footnote.weight(.bold))
            .foregroundColor(AppTheme.textSecondary)
            .padding(.top, 4)
    }
}
