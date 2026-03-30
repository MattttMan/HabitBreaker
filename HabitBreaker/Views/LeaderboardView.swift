import SwiftUI

struct LeaderboardView: View {
    @StateObject private var vm = LeaderboardViewModel()
    @State private var filter: LeaderboardViewModel.LeaderboardFilter = .totalDonated

    var body: some View {
        NavigationStack {
            ZStack {
                DS.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Filter pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DS.s8) {
                            ForEach(LeaderboardViewModel.LeaderboardFilter.allCases, id: \.self) { f in
                                FilterPill(title: f.rawValue, isActive: filter == f) {
                                    filter = f
                                    vm.applyFilter(f)
                                }
                            }
                        }
                        .padding(.horizontal, DS.s16)
                        .padding(.vertical, DS.s12)
                    }

                    HairlineDivider()

                    if vm.isLoading && vm.entries.isEmpty {
                        Spacer()
                        ProgressView().tint(DS.textSecondary)
                        Spacer()
                    } else if vm.entries.isEmpty {
                        Spacer()
                        VStack(spacing: DS.s12) {
                            Image(systemName: "trophy")
                                .font(.system(size: 36, weight: .light))
                                .foregroundColor(DS.textTertiary)
                            Text("No entries yet")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(DS.textSecondary)
                            Text("Break a habit to appear here")
                                .font(.system(size: 14))
                                .foregroundColor(DS.textTertiary)
                        }
                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            // Header stats bar
                            if let top = vm.entries.first {
                                TopDonorBanner(entry: top, filter: filter)
                                    .padding(.horizontal, DS.s16)
                                    .padding(.top, DS.s16)
                                    .padding(.bottom, DS.s8)
                            }

                            // Ranked list
                            VStack(spacing: 0) {
                                ForEach(Array(vm.entries.enumerated()), id: \.element.id) { index, entry in
                                    LeaderboardRowView(entry: entry, filter: filter, isCurrentUser: entry.id == UserDefaults.appGroup.string(forKey: "userID"))
                                    if index < vm.entries.count - 1 {
                                        HairlineDivider().padding(.horizontal, DS.s16)
                                    }
                                }
                            }
                            .background(DS.surface)
                            .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
                            .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
                            .padding(.horizontal, DS.s16)

                            // Your rank footer
                            if let rank = vm.userRank {
                                HStack {
                                    Text("Your rank: #\(rank)")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(DS.blue)
                                    Spacer()
                                    Text("Keep going")
                                        .font(.system(size: 13))
                                        .foregroundColor(DS.textTertiary)
                                }
                                .padding(.horizontal, DS.s16)
                                .padding(.top, DS.s12)
                            }

                            Spacer(minLength: DS.s48)
                        }
                        .refreshable { await vm.fetch() }
                    }
                }
            }
            .navigationTitle("Leaderboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await vm.fetch() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(DS.textSecondary)
                    }
                }
            }
        }
        .task { await vm.fetch() }
    }
}

// MARK: - Filter Pill

struct FilterPill: View {
    let title: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isActive ? .semibold : .regular))
                .foregroundColor(isActive ? DS.bg : DS.textSecondary)
                .padding(.horizontal, DS.s14)
                .padding(.vertical, DS.s8)
                .background(isActive ? DS.textPrimary : DS.surfaceHigh)
                .cornerRadius(100)
                .overlay(
                    Capsule().stroke(isActive ? Color.clear : DS.border, lineWidth: 1)
                )
        }
    }
}

// MARK: - Top Donor Banner (replaces podium)

struct TopDonorBanner: View {
    let entry: LeaderboardEntry
    let filter: LeaderboardViewModel.LeaderboardFilter

    var metric: String {
        switch filter {
        case .totalDonated: return "$\(String(format: "%.0f", entry.totalDonated)) donated"
        case .totalBreaches: return "\(entry.totalBreaches) breaches"
        case .streak: return "\(entry.streak)-day streak"
        }
    }

    var body: some View {
        HStack(spacing: DS.s16) {
            AvatarView(name: entry.displayName, size: 44)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: DS.s8) {
                    Text("#1")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(DS.bg)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(DS.amber)
                        .cornerRadius(4)
                    Text(entry.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(DS.textPrimary)
                }
                Text(metric)
                    .font(.system(size: 13))
                    .foregroundColor(DS.textSecondary)
            }

            Spacer()

            Text("Top")
                .font(.system(size: 11, weight: .bold))
                .tracking(0.5)
                .foregroundColor(DS.amber)
        }
        .padding(DS.s16)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
        .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.amber.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Leaderboard Row

struct LeaderboardRowView: View {
    let entry: LeaderboardEntry
    let filter: LeaderboardViewModel.LeaderboardFilter
    let isCurrentUser: Bool

    var metric: String {
        switch filter {
        case .totalDonated: return "$\(String(format: "%.0f", entry.totalDonated))"
        case .totalBreaches: return "\(entry.totalBreaches)"
        case .streak: return "\(entry.streak)d"
        }
    }

    var body: some View {
        HStack(spacing: DS.s12) {
            Text("\(entry.rank)")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(DS.textTertiary)
                .frame(width: 24, alignment: .trailing)
                .monospacedDigit()

            AvatarView(name: entry.displayName, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: DS.s8) {
                    Text(entry.displayName)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(isCurrentUser ? DS.blue : DS.textPrimary)

                    if isCurrentUser {
                        Text("YOU")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(0.5)
                            .foregroundColor(DS.bg)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(DS.blue)
                            .cornerRadius(3)
                    }
                }

                if let habit = entry.topHabit {
                    Text(habit.displayName)
                        .font(.system(size: 11))
                        .foregroundColor(DS.textTertiary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }

            Spacer()

            Text(metric)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(DS.textPrimary)
                .monospacedDigit()
        }
        .padding(.horizontal, DS.s16)
        .padding(.vertical, DS.s14)
        .background(isCurrentUser ? DS.blue.opacity(0.05) : Color.clear)
    }
}

// MARK: - Avatar

struct AvatarView: View {
    let name: String
    let size: CGFloat

    var initials: String {
        let words = name.components(separatedBy: " ")
        let letters = words.compactMap { $0.first }.prefix(2).map(String.init)
        return letters.joined().uppercased()
    }

    var body: some View {
        ZStack {
            Circle().fill(DS.surfaceHigh)
            Text(initials)
                .font(.system(size: size * 0.33, weight: .semibold))
                .foregroundColor(DS.textSecondary)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Corner radius helper (needed by other views)

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
