import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appViewModel: AppViewModel

    var body: some View {
        if appViewModel.hasCompletedOnboarding {
            MainTabView()
        } else {
            OnboardingView()
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab = 0

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        // slate-900 (#0F172A) — matches card surface for seamless look
        appearance.backgroundColor = UIColor(red: 0.059, green: 0.090, blue: 0.165, alpha: 1) // #0F172A = DS.bg
        appearance.shadowColor = UIColor(red: 0.118, green: 0.227, blue: 0.373, alpha: 0.5)

        // Deselected — slate-500
        let deselected = appearance.stackedLayoutAppearance.normal
        deselected.iconColor = UIColor(red: 0.392, green: 0.455, blue: 0.545, alpha: 1)
        deselected.titleTextAttributes = [.foregroundColor: UIColor(red: 0.392, green: 0.455, blue: 0.545, alpha: 1),
                                          .font: UIFont.systemFont(ofSize: 10, weight: .medium)]

        // Selected — blue-600 (#2563EB)
        let selected = appearance.stackedLayoutAppearance.selected
        selected.iconColor = UIColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 1)
        selected.titleTextAttributes = [.foregroundColor: UIColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 1),
                                        .font: UIFont.systemFont(ofSize: 10, weight: .semibold)]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        // ZStack with DS.bg.ignoresSafeArea(.all) fills the ENTIRE screen including
        // Dynamic Island area at top and home indicator area at bottom, so there
        // are no black gaps outside the TabView's chrome.
        ZStack {
            DS.bg.ignoresSafeArea(.all)

            TabView(selection: $selectedTab) {
                DashboardView()
                    .tabItem {
                        Label("Dashboard", systemImage: selectedTab == 0 ? "house.fill" : "house")
                    }
                    .tag(0)

                LeaderboardView()
                    .tabItem {
                        Label("Leaderboard", systemImage: selectedTab == 1 ? "trophy.fill" : "trophy")
                    }
                    .tag(1)

                ProfileView()
                    .tabItem {
                        Label("Profile", systemImage: selectedTab == 2 ? "person.fill" : "person")
                    }
                    .tag(2)
            }
            .tint(DS.blue)
            .preferredColorScheme(.dark)
            .toolbarBackground(DS.bg, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
        }
    }
}
