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

        // Configure notifications
        NotificationService.shared.requestPermission()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appViewModel)
                .preferredColorScheme(.dark)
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
