import Foundation
import Combine

// MARK: - Habit Monitor Service
// Orchestrates habit monitoring, breach detection, payments, and notifications.

@MainActor
final class HabitMonitorService: ObservableObject {
    static let shared = HabitMonitorService()

    @Published var recentBreaches: [Breach] = []
    @Published var isProcessingBreach = false

    private let screenTime = ScreenTimeService.shared
    private let notifications = NotificationService.shared
    private let payment = PaymentService.shared
    private let firestore = FirestoreService.shared

    private init() {}

    // MARK: - Handle Breach

    /// Called by the DeviceActivityMonitor extension via shared UserDefaults/App Group
    func handleBreach(habitID: String, habitType: HabitType) async {
        guard !isProcessingBreach else { return }
        isProcessingBreach = true
        defer { isProcessingBreach = false }

        // Load habit from storage
        guard let habit = loadHabit(id: habitID),
              let org = Organization.presets.first(where: { $0.id == habit.organizationID }) else {
            return
        }

        print("[Monitor] Breach detected for habit: \(habitType.displayName)")

        // 1. Send immediate notification
        notifications.sendBreachAlert(
            habit: habit,
            amount: habit.penaltyAmount,
            orgName: org.name
        )

        // 2. Charge the user
        var breach = Breach(
            habitID: habitID,
            habitType: habitType,
            penaltyAmount: habit.penaltyAmount,
            organizationID: org.id,
            organizationName: org.name
        )

        do {
            let paymentIntentID = try await payment.chargeForBreach(
                amount: habit.penaltyAmount,
                organizationStripeAccountID: org.stripeAccountID,
                description: "HabitBreaker penalty: \(habitType.displayName)"
            )
            breach.paymentStatus = .charged
            breach.paymentIntentID = paymentIntentID
            print("[Monitor] Successfully charged $\(habit.penaltyAmount)")
        } catch {
            breach.paymentStatus = .failed
            print("[Monitor] Payment failed: \(error)")
        }

        // 3. Record breach locally and in Firestore
        recentBreaches.insert(breach, at: 0)
        saveBreachLocally(breach)

        if let userID = UserDefaults.appGroup.string(forKey: "userID") {
            try? await firestore.recordBreach(breach, userID: userID)
            await updateUserStatsInFirestore(userID: userID, breach: breach)
        }
    }

    // MARK: - Update Monitoring

    func refreshMonitoring(habits: [Habit]) {
        screenTime.stopMonitoring()
        let activeHabits = habits.filter { $0.isActive }
        if !activeHabits.isEmpty {
            screenTime.startMonitoring(habits: activeHabits)
        }
    }

    // MARK: - Local Persistence

    private func loadHabit(id: String) -> Habit? {
        guard let data = UserDefaults.appGroup.data(forKey: "habit_\(id)"),
              let habit = try? JSONDecoder().decode(Habit.self, from: data) else {
            return nil
        }
        return habit
    }

    func saveHabitLocally(_ habit: Habit) {
        if let data = try? JSONEncoder().encode(habit) {
            UserDefaults.appGroup.set(data, forKey: "habit_\(habit.id)")
        }
    }

    private func saveBreachLocally(_ breach: Breach) {
        var breaches = loadBreachesLocally()
        breaches.insert(breach, at: 0)
        // Keep last 100 breaches
        let trimmed = Array(breaches.prefix(100))
        if let data = try? JSONEncoder().encode(trimmed) {
            UserDefaults.appGroup.set(data, forKey: "breaches")
        }
    }

    func loadBreachesLocally() -> [Breach] {
        guard let data = UserDefaults.appGroup.data(forKey: "breaches"),
              let breaches = try? JSONDecoder().decode([Breach].self, from: data) else {
            return []
        }
        return breaches
    }

    // MARK: - Stats

    private func updateUserStatsInFirestore(userID: String, breach: Breach) async {
        let allBreaches = loadBreachesLocally()
        let totalDonated = allBreaches
            .filter { $0.paymentStatus == .charged }
            .reduce(0) { $0 + $1.penaltyAmount }
        let streak = calculateCurrentStreak(breaches: allBreaches)
        let topHabit = Dictionary(grouping: allBreaches, by: { $0.habitType })
            .max(by: { $0.value.count < $1.value.count })?.key

        // Update user stats in Firestore
        try? await firestore.updateUserStats(
            userID: userID,
            breaches: allBreaches.count,
            donated: totalDonated,
            streak: streak
        )

        // Update leaderboard entry
        let displayName = UserDefaults.appGroup.string(forKey: "displayName") ?? "Anonymous"
        try? await firestore.updateLeaderboardEntry(
            userID: userID,
            donated: totalDonated,
            breaches: allBreaches.count,
            habitType: topHabit,
            streak: streak,
            displayName: displayName
        )

        // Notify AppViewModel to refresh in-memory user stats
        NotificationCenter.default.post(
            name: .habitBreakerStatsDidChange,
            object: nil,
            userInfo: ["breaches": allBreaches.count, "donated": totalDonated, "streak": streak]
        )
    }

    func calculateCurrentStreak(breaches: [Breach]) -> Int {
        guard !breaches.isEmpty else {
            if let joinDate = UserDefaults.appGroup.object(forKey: "joinDate") as? Date {
                return Calendar.current.dateComponents([.day], from: joinDate, to: Date()).day ?? 0
            }
            return 0
        }
        // Bug fix: was force-unwrapping first! — use guard instead
        guard let lastBreach = breaches.sorted(by: { $0.detectedAt > $1.detectedAt }).first else {
            return 0
        }
        return Calendar.current.dateComponents([.day], from: lastBreach.detectedAt, to: Date()).day ?? 0
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let habitBreakerStatsDidChange = Notification.Name("habitBreakerStatsDidChange")
}

// MARK: - UserDefaults App Group

extension UserDefaults {
    static var appGroup: UserDefaults {
        UserDefaults(suiteName: "group.com.habitbreaker.app") ?? .standard
    }
}
