import SwiftUI

@main
struct TheoVongApp: App {
    @StateObject private var store = DataStore()
    @StateObject private var security = SecurityManager()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        NotificationManager.shared.configure()

        // Minimalist dark tab bar & navigation styling
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = UIColor.black
        tabAppearance.shadowColor = UIColor(white: 1.0, alpha: 0.08)
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = UIColor.black
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabView()
                    .environmentObject(store)
                    .environmentObject(security)

                if security.isLockEnabled && !security.isUnlocked {
                    LockScreenView()
                        .environmentObject(security)
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .preferredColorScheme(.dark)
            .tint(AppTheme.accent)
            .onChange(of: scenePhase) { newPhase in
                if newPhase == .background {
                    security.lockIfNeeded()
                }
            }
        }
    }
}
