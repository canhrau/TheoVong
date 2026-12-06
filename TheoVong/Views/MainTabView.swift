import SwiftUI

enum MainTab: Int, CaseIterable {
    case schedule = 0
    case plans = 1
    case assistant = 2
    case videos = 3
    case socials = 4
}

struct MainTabView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var security: SecurityManager

    // Main screen defaults to "Sai vặt" (center tab)
    @State private var selectedTab: MainTab = .assistant
    @State private var showSearch = false
    @State private var showSettings = false

    var body: some View {
        TabView(selection: $selectedTab) {
            ScheduleView(showSearch: $showSearch, showSettings: $showSettings)
                .tabItem {
                    Label("Lịch", systemImage: "calendar")
                }
                .tag(MainTab.schedule)

            PlansView(showSearch: $showSearch, showSettings: $showSettings)
                .tabItem {
                    Label("Kế hoạch", systemImage: "checklist")
                }
                .tag(MainTab.plans)

            AssistantChatView(showSearch: $showSearch, showSettings: $showSettings)
                .tabItem {
                    Label("Sai vặt", systemImage: "sparkles")
                }
                .tag(MainTab.assistant)

            VideoIdeasView(showSearch: $showSearch, showSettings: $showSettings)
                .tabItem {
                    Label("Media", systemImage: "play.square.stack.fill")
                }
                .tag(MainTab.videos)

            SocialAccountsView(showSearch: $showSearch, showSettings: $showSettings)
                .tabItem {
                    Label("MXH", systemImage: "at.circle.fill")
                }
                .tag(MainTab.socials)
        }
        .accentColor(AppTheme.accent)
        .sheet(isPresented: $showSearch) {
            GlobalSearchView(selectedTab: $selectedTab)
                .environmentObject(store)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
                .environmentObject(security)
        }
    }
}

struct TopBarButtons: View {
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    var body: some View {
        HStack(spacing: 14) {
            Button {
                showSearch = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(Circle())
            }

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(Circle())
            }
        }
    }
}
