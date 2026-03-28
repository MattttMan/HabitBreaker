import Foundation

// MARK: - Firestore Service
// SETUP REQUIRED:
//   1. Create a Firebase project at https://console.firebase.google.com
//   2. Add iOS app with bundle ID: com.habitbreaker.app
//   3. Download GoogleService-Info.plist and add to Xcode project
//   4. The Firebase SDK is included via SPM (see project.yml)

final class FirestoreService: ObservableObject {
    static let shared = FirestoreService()

    private init() {}

    // MARK: - User Operations

    func createUser(_ user: AppUser) async throws {
        // TODO: Replace with actual Firestore call
        // let db = Firestore.firestore()
        // try await db.collection("users").document(user.id).setData(from: user)
        print("[Firestore] Created user: \(user.id)")
    }

    func fetchUser(id: String) async throws -> AppUser? {
        // TODO:
        // let db = Firestore.firestore()
        // let doc = try await db.collection("users").document(id).getDocument()
        // return try doc.data(as: AppUser.self)
        return nil
    }

    func updateUserStats(userID: String, breaches: Int, donated: Double, streak: Int) async throws {
        // TODO:
        // let db = Firestore.firestore()
        // try await db.collection("users").document(userID).updateData([
        //     "totalBreaches": breaches,
        //     "totalDonated": donated,
        //     "currentStreak": streak
        // ])
        print("[Firestore] Updated stats for user: \(userID)")
    }

    // MARK: - Habit Operations

    func saveHabit(_ habit: Habit, userID: String) async throws {
        // TODO:
        // let db = Firestore.firestore()
        // try await db.collection("users").document(userID)
        //     .collection("habits").document(habit.id).setData(from: habit)
        print("[Firestore] Saved habit: \(habit.type.rawValue)")
    }

    func fetchHabits(userID: String) async throws -> [Habit] {
        // TODO:
        // let db = Firestore.firestore()
        // let snapshot = try await db.collection("users").document(userID)
        //     .collection("habits").getDocuments()
        // return try snapshot.documents.compactMap { try $0.data(as: Habit.self) }
        return []
    }

    func deleteHabit(habitID: String, userID: String) async throws {
        // TODO:
        // let db = Firestore.firestore()
        // try await db.collection("users").document(userID)
        //     .collection("habits").document(habitID).delete()
        print("[Firestore] Deleted habit: \(habitID)")
    }

    // MARK: - Breach Operations

    func recordBreach(_ breach: Breach, userID: String) async throws {
        // TODO:
        // let db = Firestore.firestore()
        // try await db.collection("users").document(userID)
        //     .collection("breaches").document(breach.id).setData(from: breach)
        print("[Firestore] Recorded breach: \(breach.habitType.rawValue)")
    }

    func fetchBreaches(userID: String) async throws -> [Breach] {
        // TODO:
        // let db = Firestore.firestore()
        // let snapshot = try await db.collection("users").document(userID)
        //     .collection("breaches").order(by: "detectedAt", descending: true).getDocuments()
        // return try snapshot.documents.compactMap { try $0.data(as: Breach.self) }
        return []
    }

    // MARK: - Leaderboard Operations

    func fetchLeaderboard(limit: Int = 50) async throws -> [LeaderboardEntry] {
        // TODO:
        // let db = Firestore.firestore()
        // let snapshot = try await db.collection("leaderboard")
        //     .order(by: "totalDonated", descending: true)
        //     .limit(to: limit)
        //     .getDocuments()
        // return try snapshot.documents.enumerated().map { index, doc in
        //     var entry = try doc.data(as: LeaderboardEntry.self)
        //     entry.rank = index + 1
        //     return entry
        // }

        // MOCK data for development
        return mockLeaderboard()
    }

    func updateLeaderboardEntry(userID: String, donated: Double, breaches: Int, habitType: HabitType?, streak: Int, displayName: String) async throws {
        // TODO:
        // let db = Firestore.firestore()
        // let entry: [String: Any] = [
        //     "id": userID,
        //     "displayName": displayName,
        //     "totalDonated": donated,
        //     "totalBreaches": breaches,
        //     "topHabit": habitType?.rawValue ?? "",
        //     "streak": streak,
        //     "updatedAt": FieldValue.serverTimestamp()
        // ]
        // try await db.collection("leaderboard").document(userID).setData(entry, merge: true)
        print("[Firestore] Updated leaderboard for: \(userID)")
    }

    // MARK: - Mock Data

    private func mockLeaderboard() -> [LeaderboardEntry] {
        let names = ["CoachMike", "SarahStrong", "NoPhone2024", "GrindMode", "Disciplined_D",
                     "HabitHero", "StayFocused", "CleanLiving", "MindfulMatt", "ZeroWaste"]
        return names.enumerated().map { index, name in
            LeaderboardEntry(
                id: "mock_\(index)",
                rank: index + 1,
                displayName: name,
                avatarURL: nil,
                totalDonated: Double.random(in: 50...2000),
                totalBreaches: Int.random(in: 5...100),
                topHabit: HabitType.allCases.randomElement(),
                streak: Int.random(in: 0...60)
            )
        }.sorted { $0.totalDonated > $1.totalDonated }
    }
}
