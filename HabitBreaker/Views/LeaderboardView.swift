import SwiftUI

struct LeaderboardView: View {
    @StateObject private var vm = LeaderboardViewModel()
    @State private var selectedFilter: LeaderboardViewModel.LeaderboardFilter = .totalDonated

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Filter Picker
                    Picker("Filter", selection: $selectedFilter) {
                        ForEach(LeaderboardViewModel.LeaderboardFilter.allCases, id: \.self) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .onChange(of: selectedFilter) { _, new in
                        vm.applyFilter(new)
                    }

                    if vm.isLoading && vm.entries.isEmpty {
                        Spacer()
                        ProgressView()
                            .tint(.red)
                            .scaleEffect(1.5)
                        Spacer()
                    } else if vm.entries.isEmpty {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.gray.opacity(0.3))
                            Text("No entries yet")
                                .font(.headline)
                                .foregroundColor(.gray)
                            Text("Break a habit to appear here")
                                .font(.subheadline)
                                .foregroundColor(.gray.opacity(0.6))
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 10) {
                                // Top 3 podium
                                if vm.entries.count >= 3 {
                                    PodiumView(
                                        first: vm.entries[0],
                                        second: vm.entries[1],
                                        third: vm.entries[2],
                                        filter: selectedFilter
                                    )
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                }

                                // Rest of leaderboard
                                ForEach(vm.entries.dropFirst(3)) { entry in
                                    LeaderboardRowView(entry: entry, filter: selectedFilter)
                                        .padding(.horizontal, 16)
                                }

                                // User's rank
                                if let rank = vm.userRank {
                                    Divider()
                                        .background(Color.white.opacity(0.1))
                                        .padding(.horizontal, 16)

                                    HStack {
                                        Text("Your rank: #\(rank)")
                                            .font(.subheadline.bold())
                                            .foregroundColor(.red)
                                        Spacer()
                                        Text("Keep going!")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                }
                            }
                            .padding(.bottom, 32)
                        }
                        .refreshable { await vm.fetch() }
                    }
                }
            }
            .navigationTitle("Leaderboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await vm.fetch() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.red)
                    }
                }
            }
        }
        .task { await vm.fetch() }
    }
}

// MARK: - Podium

struct PodiumView: View {
    let first: LeaderboardEntry
    let second: LeaderboardEntry
    let third: LeaderboardEntry
    let filter: LeaderboardViewModel.LeaderboardFilter

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            PodiumColumn(entry: second, position: 2, height: 80, filter: filter)
            PodiumColumn(entry: first, position: 1, height: 110, filter: filter)
            PodiumColumn(entry: third, position: 3, height: 60, filter: filter)
        }
        .padding(.vertical, 8)
    }
}

struct PodiumColumn: View {
    let entry: LeaderboardEntry
    let position: Int
    let height: CGFloat
    let filter: LeaderboardViewModel.LeaderboardFilter

    var medal: String {
        switch position {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return ""
        }
    }

    var value: String {
        switch filter {
        case .totalDonated: return "$\(String(format: "%.0f", entry.totalDonated))"
        case .totalBreaches: return "\(entry.totalBreaches)"
        case .streak: return "\(entry.streak)d"
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            Text(medal)
                .font(.title2)

            AvatarView(name: entry.displayName, size: 46)

            Text(entry.displayName)
                .font(.caption.bold())
                .foregroundColor(.white)
                .lineLimit(1)

            Text(value)
                .font(.caption2)
                .foregroundColor(.red)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [podiumColor.opacity(0.7), podiumColor.opacity(0.2)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .cornerRadius(8, corners: [.topLeft, .topRight])
        }
        .frame(maxWidth: .infinity)
    }

    var podiumColor: Color {
        switch position {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .brown
        default: return .gray
        }
    }
}

// MARK: - Leaderboard Row

struct LeaderboardRowView: View {
    let entry: LeaderboardEntry
    let filter: LeaderboardViewModel.LeaderboardFilter

    var value: String {
        switch filter {
        case .totalDonated: return "$\(String(format: "%.2f", entry.totalDonated))"
        case .totalBreaches: return "\(entry.totalBreaches) breaches"
        case .streak: return "\(entry.streak) days"
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            Text("#\(entry.rank)")
                .font(.subheadline.bold())
                .foregroundColor(.gray)
                .frame(width: 36)

            AvatarView(name: entry.displayName, size: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.displayName)
                    .font(.subheadline.bold())
                    .foregroundColor(.white)

                if let habit = entry.topHabit {
                    HStack(spacing: 4) {
                        Image(systemName: habit.systemImage)
                            .font(.caption2)
                            .foregroundColor(Color(hex: habit.color))
                        Text(habit.displayName)
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
            }

            Spacer()

            Text(value)
                .font(.subheadline.bold())
                .foregroundColor(.red)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
    }
}

// MARK: - Avatar View

struct AvatarView: View {
    let name: String
    let size: CGFloat

    var initials: String {
        name.components(separatedBy: " ")
            .compactMap { $0.first }
            .prefix(2)
            .map(String.init)
            .joined()
            .uppercased()
    }

    var color: Color {
        let colors: [Color] = [.red, .orange, .blue, .purple, .green, .pink]
        let index = abs(name.hashValue) % colors.count
        return colors[index]
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.3))
            Text(initials)
                .font(.system(size: size * 0.35, weight: .bold))
                .foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Corner Radius Helper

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
