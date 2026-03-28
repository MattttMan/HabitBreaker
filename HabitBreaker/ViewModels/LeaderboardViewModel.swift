import Foundation

@MainActor
final class LeaderboardViewModel: ObservableObject {
    @Published var entries: [LeaderboardEntry] = []
    @Published var userRank: Int?
    @Published var isLoading = false
    @Published var selectedFilter: LeaderboardFilter = .totalDonated

    private let firestore = FirestoreService.shared

    enum LeaderboardFilter: String, CaseIterable {
        case totalDonated = "Most Donated"
        case totalBreaches = "Most Breaches"
        case streak = "Longest Streak"
    }

    func fetch() async {
        isLoading = true
        defer { isLoading = false }

        if let fetched = try? await firestore.fetchLeaderboard() {
            entries = sortedEntries(fetched)

            if let userID = UserDefaults.appGroup.string(forKey: "userID") {
                userRank = entries.firstIndex(where: { $0.id == userID }).map { $0 + 1 }
            }
        }
    }

    func applyFilter(_ filter: LeaderboardFilter) {
        selectedFilter = filter
        entries = sortedEntries(entries)
    }

    private func sortedEntries(_ raw: [LeaderboardEntry]) -> [LeaderboardEntry] {
        let sorted: [LeaderboardEntry]
        switch selectedFilter {
        case .totalDonated:
            sorted = raw.sorted { $0.totalDonated > $1.totalDonated }
        case .totalBreaches:
            sorted = raw.sorted { $0.totalBreaches > $1.totalBreaches }
        case .streak:
            sorted = raw.sorted { $0.streak > $1.streak }
        }
        return sorted.enumerated().map { index, entry in
            var e = entry; e.rank = index + 1; return e
        }
    }
}
