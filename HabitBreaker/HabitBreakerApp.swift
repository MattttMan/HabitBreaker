import SwiftUI
import UserNotifications

// MARK: - SETUP REQUIRED BEFORE FIRST BUILD
// 1. Add GoogleService-Info.plist to this target (from Firebase Console)
// 2. Replace Stripe publishable key in PaymentService.swift
// 3. Deploy the backend (see /backend/README.md)
// 4. Request Apple entitlements: com.apple.developer.family-controls
//    (Apply at: https://developer.apple.com/contact/request/family-controls-distribution)
// 5. Set up App Group: group.com.habitbreaker.app
// 6. Configure Push Notifications capability in Xcode

@main
struct HabitBreakerApp: App {
    @StateObject private var appViewModel = AppViewModel()

    init() {
        // TODO: Firebase setup
        // FirebaseApp.configure()

        let navBg = UIColor(red: 0.059, green: 0.090, blue: 0.165, alpha: 1) // #0F172A

        // Fill UIWindow background — prevents black gaps at status bar and home indicator
        UIWindow.appearance().backgroundColor = navBg

        // UIKit navigation bar appearance — set ALL four types so there is no transparent
        // fallback on scroll-edge, compact, or large-title states.
        let navApp = UINavigationBarAppearance()
        navApp.configureWithOpaqueBackground()
        navApp.backgroundColor = navBg
        navApp.shadowColor = .clear
        navApp.largeTitleTextAttributes = [.foregroundColor: UIColor(red: 0.973, green: 0.980, blue: 0.988, alpha: 1)]
        navApp.titleTextAttributes = [.foregroundColor: UIColor(red: 0.973, green: 0.980, blue: 0.988, alpha: 1)]
        UINavigationBar.appearance().standardAppearance = navApp
        UINavigationBar.appearance().scrollEdgeAppearance = navApp
        UINavigationBar.appearance().compactAppearance = navApp
        UINavigationBar.appearance().compactScrollEdgeAppearance = navApp
        UINavigationBar.appearance().tintColor = UIColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 1) // DS.blue

        // Configure notifications
        NotificationService.shared.requestPermission()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appViewModel)
                .preferredColorScheme(.dark)
                .background(DS.surface.ignoresSafeArea())
                .onAppear {
                    // Set UIWindow background so status-bar area and home-indicator
                    // area match the app surface color instead of system black.
                    // DS.bg = #0F172A — fill window so status bar + home indicator are navy
                    UIApplication.shared.connectedScenes
                        .compactMap { $0 as? UIWindowScene }
                        .flatMap { $0.windows }
                        .forEach { $0.backgroundColor = UIColor(red: 0.059, green: 0.090, blue: 0.165, alpha: 1) }
                }
                .onReceive(
                    NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
                ) { _ in
                    NotificationService.shared.clearBadge()
                    // Check for pending breaches from the monitor extension
                    checkForMonitorBreaches()
                }
        }
    }

    // Poll the App Group shared storage for breach events from the monitor extension
    private func checkForMonitorBreaches() {
        let defaults = UserDefaults.appGroup
        guard let pendingBreachData = defaults.data(forKey: "pendingBreach"),
              let pending = try? JSONDecoder().decode(PendingBreach.self, from: pendingBreachData) else {
            return
        }

        // Clear the pending breach immediately to avoid double-processing
        defaults.removeObject(forKey: "pendingBreach")

        Task {
            await HabitMonitorService.shared.handleBreach(
                habitID: pending.habitID,
                habitType: pending.habitType
            )
        }
    }
}

// Lightweight struct written by the monitor extension, read by the main app
struct PendingBreach: Codable {
    let habitID: String
    let habitType: HabitType
    let detectedAt: Date
}
