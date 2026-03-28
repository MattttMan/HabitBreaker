import Foundation

struct AppUser: Identifiable, Codable {
    var id: String
    var displayName: String
    var email: String
    var avatarURL: String?
    var joinedAt: Date = Date()

    // Stats
    var totalBreaches: Int = 0
    var totalDonated: Double = 0.0
    var currentStreak: Int = 0        // Days without any breach
    var longestStreak: Int = 0
    var activeHabitsCount: Int = 0

    // Payment
    var stripeCustomerID: String?
    var hasPaymentMethod: Bool = false

    // Leaderboard
    var isPublicOnLeaderboard: Bool = true
    var leaderboardRank: Int?
}

struct LeaderboardEntry: Identifiable, Codable {
    var id: String
    var rank: Int
    var displayName: String
    var avatarURL: String?
    var totalDonated: Double
    var totalBreaches: Int
    var topHabit: HabitType?
    var streak: Int
}
