import Foundation
import FamilyControls
import Combine

@MainActor
final class HabitsViewModel: ObservableObject {
    @Published var habits: [Habit] = []
    @Published var breaches: [Breach] = []
    @Published var isLoading = false
    @Published var totalDonated: Double = 0
    @Published var currentStreak: Int = 0

    private let firestore = FirestoreService.shared
    private let monitor = HabitMonitorService.shared
    private let screenTime = ScreenTimeService.shared

    init() {
        loadLocalData()
    }

    // MARK: - Load

    func loadLocalData() {
        breaches = monitor.loadBreachesLocally()
        totalDonated = breaches
            .filter { $0.paymentStatus == .charged }
            .reduce(0) { $0 + $1.penaltyAmount }
        currentStreak = monitor.calculateCurrentStreak(breaches: breaches)
    }

    func fetchFromFirestore(userID: String) async {
        isLoading = true
        defer { isLoading = false }

        async let remoteHabits = firestore.fetchHabits(userID: userID)
        async let remoteBreaches = firestore.fetchBreaches(userID: userID)

        if let h = try? await remoteHabits, !h.isEmpty {
            habits = h
            saveHabitsLocally()
        }
        if let b = try? await remoteBreaches {
            breaches = b
            totalDonated = b.filter { $0.paymentStatus == .charged }.reduce(0) { $0 + $1.penaltyAmount }
        }
    }

    // MARK: - Add Habit

    func addHabit(
        type: HabitType,
        penaltyAmount: Double,
        organizationID: String,
        dailyLimitMinutes: Int = 30,
        bedtime: Date? = nil,
        screenTimeSelection: FamilyActivitySelection? = nil
    ) async {
        var habit = Habit(
            type: type,
            penaltyAmount: penaltyAmount,
            organizationID: organizationID,
            dailyLimitMinutes: dailyLimitMinutes
        )

        if let bedtime { habit.bedtime = bedtime }

        if let selection = screenTimeSelection,
           let data = try? PropertyListEncoder().encode(selection) {
            habit.screenTimeSelectionData = data
        }

        habits.append(habit)
        saveHabitsLocally()
        monitor.saveHabitLocally(habit)

        if let userID = UserDefaults.appGroup.string(forKey: "userID") {
            try? await firestore.saveHabit(habit, userID: userID)
        }

        monitor.refreshMonitoring(habits: habits)
    }

    // MARK: - Update Habit

    func updateHabit(_ habit: Habit) async {
        guard let index = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        habits[index] = habit
        saveHabitsLocally()
        monitor.saveHabitLocally(habit)

        if let userID = UserDefaults.appGroup.string(forKey: "userID") {
            try? await firestore.saveHabit(habit, userID: userID)
        }

        monitor.refreshMonitoring(habits: habits)
    }

    // MARK: - Delete Habit

    func deleteHabit(_ habit: Habit) async {
        habits.removeAll { $0.id == habit.id }
        saveHabitsLocally()

        if let userID = UserDefaults.appGroup.string(forKey: "userID") {
            try? await firestore.deleteHabit(habitID: habit.id, userID: userID)
        }

        monitor.refreshMonitoring(habits: habits)
    }

    func toggleHabit(_ habit: Habit) async {
        var updated = habit
        updated.isActive.toggle()
        await updateHabit(updated)
    }

    // MARK: - Stats

    func stats(for habitType: HabitType) -> (breaches: Int, donated: Double) {
        let habitBreaches = breaches.filter { $0.habitType == habitType }
        let donated = habitBreaches
            .filter { $0.paymentStatus == .charged }
            .reduce(0) { $0 + $1.penaltyAmount }
        return (habitBreaches.count, donated)
    }

    var topHabit: HabitType? {
        let counts = Dictionary(grouping: breaches, by: { $0.habitType })
            .mapValues { $0.count }
        return counts.max(by: { $0.value < $1.value })?.key
    }

    // MARK: - Persistence

    private func saveHabitsLocally() {
        if let data = try? JSONEncoder().encode(habits) {
            UserDefaults.appGroup.set(data, forKey: "habits")
        }
    }

    func loadHabitsFromLocal() {
        guard let data = UserDefaults.appGroup.data(forKey: "habits"),
              let saved = try? JSONDecoder().decode([Habit].self, from: data) else { return }
        habits = saved
    }
}
