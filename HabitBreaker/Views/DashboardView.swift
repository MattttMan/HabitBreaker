import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @StateObject private var habitsVM = HabitsViewModel()
    @StateObject private var screenTime = ScreenTimeService.shared
    @State private var showAddHabit = false
    @State private var selectedBreach: Breach?
    @State private var showSimulateBreach = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Screen Time permission banner (if not authorized)
                    if screenTime.authorizationStatus != .authorized && !habitsVM.habits.isEmpty {
                        PermissionBanner {
                            Task { await screenTime.requestAuthorization() }
                        }
                    }

                    // Stats Header
                    StatsHeaderView(
                        totalDonated: habitsVM.totalDonated,
                        streak: habitsVM.currentStreak,
                        activeHabits: habitsVM.habits.filter { $0.isActive }.count
                    )

                    // Active Habits
                    if habitsVM.habits.isEmpty {
                        EmptyHabitsView { showAddHabit = true }
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Active Habits", action: "Add", onAction: {
                                showAddHabit = true
                            })

                            ForEach(habitsVM.habits) { habit in
                                HabitCardView(habit: habit, habitsVM: habitsVM)
                            }
                        }
                    }

                    // Recent Breaches
                    if !habitsVM.breaches.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Recent Breaches", action: nil)

                            ForEach(habitsVM.breaches.prefix(5)) { breach in
                                BreachRowView(breach: breach)
                                    .onTapGesture { selectedBreach = breach }
                            }
                        }
                    }

                    // Debug: Simulate Breach (only in DEBUG builds)
                    #if DEBUG
                    if !habitsVM.habits.isEmpty {
                        SimulateBreachButton(habits: habitsVM.habits) {
                            habitsVM.loadLocalData()
                        }
                    }
                    #endif
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(Color.black)
            .navigationTitle("HabitBreaker")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddHabit = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.red)
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showAddHabit) {
                AddHabitView(habitsVM: habitsVM)
                    .onDisappear { habitsVM.loadLocalData() }
            }
            .sheet(item: $selectedBreach) { breach in
                BreachDetailView(breach: breach)
            }
        }
        .onAppear {
            habitsVM.loadHabitsFromLocal()
            habitsVM.loadLocalData()
            if let userID = UserDefaults.appGroup.string(forKey: "userID") {
                Task { await habitsVM.fetchFromFirestore(userID: userID) }
            }
        }
        // Refresh stats whenever a breach is processed
        .onReceive(NotificationCenter.default.publisher(for: .habitBreakerStatsDidChange)) { _ in
            habitsVM.loadLocalData()
        }
    }
}

// MARK: - Permission Banner

struct PermissionBanner: View {
    let onGrant: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.shield.fill")
                .foregroundColor(.orange)
                .font(.title2)

            VStack(alignment: .leading, spacing: 2) {
                Text("Screen Time access needed")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Text("Required to detect habit breaches automatically")
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            Button("Grant", action: onGrant)
                .font(.caption.bold())
                .foregroundColor(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.orange)
                .cornerRadius(8)
        }
        .padding(14)
        .background(Color.orange.opacity(0.12))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.3), lineWidth: 1))
        .cornerRadius(14)
    }
}

// MARK: - Simulate Breach (DEBUG only)

#if DEBUG
struct SimulateBreachButton: View {
    let habits: [Habit]
    let onComplete: () -> Void
    @State private var isSimulating = false
    @State private var showPicker = false
    @State private var selectedHabit: Habit?

    var body: some View {
        VStack(spacing: 8) {
            Button {
                showPicker = true
            } label: {
                HStack {
                    Image(systemName: "bolt.fill")
                    Text("Simulate Breach")
                }
                .font(.subheadline.bold())
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(Color.orange.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange.opacity(0.3)))
                .cornerRadius(12)
            }

            Text("DEBUG BUILD ONLY")
                .font(.caption2)
                .foregroundColor(.gray.opacity(0.5))
        }
        .confirmationDialog("Simulate which habit breach?", isPresented: $showPicker, titleVisibility: .visible) {
            ForEach(habits) { habit in
                Button(habit.type.displayName) {
                    simulate(habit: habit)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .overlay {
            if isSimulating {
                ZStack {
                    Color.black.opacity(0.6)
                    VStack(spacing: 12) {
                        ProgressView().tint(.orange)
                        Text("Simulating breach…").foregroundColor(.white).font(.caption)
                    }
                    .padding(24)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(16)
                }
            }
        }
    }

    private func simulate(habit: Habit) {
        isSimulating = true
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        Task {
            await HabitMonitorService.shared.handleBreach(
                habitID: habit.id,
                habitType: habit.type
            )
            isSimulating = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            onComplete()
        }
    }
}
#endif

// MARK: - Stats Header

struct StatsHeaderView: View {
    let totalDonated: Double
    let streak: Int
    let activeHabits: Int

    var body: some View {
        HStack(spacing: 12) {
            StatCard(
                value: "$\(String(format: "%.0f", totalDonated))",
                label: "Donated",
                color: .red,
                icon: "dollarsign.circle.fill"
            )
            StatCard(
                value: "\(streak)d",
                label: "Streak",
                color: .orange,
                icon: "flame.fill"
            )
            StatCard(
                value: "\(activeHabits)",
                label: "Tracked",
                color: .blue,
                icon: "eye.fill"
            )
        }
        .padding(.top, 8)
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }
}

// MARK: - Empty State

struct EmptyHabitsView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "shield.slash.fill")
                .font(.system(size: 56))
                .foregroundColor(.gray.opacity(0.4))

            VStack(spacing: 8) {
                Text("No habits tracked yet")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("Add your first habit and set a financial stake to start holding yourself accountable.")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }

            Button(action: onAdd) {
                Text("Add First Habit")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(height: 50)
                    .frame(maxWidth: .infinity)
                    .background(Color.red)
                    .cornerRadius(14)
            }
        }
        .padding(32)
        .background(Color.white.opacity(0.05))
        .cornerRadius(20)
        .padding(.top, 20)
    }
}

// MARK: - Section Header

struct SectionHeader: View {
    let title: String
    let action: String?
    var onAction: (() -> Void)?

    init(title: String, action: String?, onAction: (() -> Void)? = nil) {
        self.title = title
        self.action = action
        self.onAction = onAction
    }

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundColor(.white)
            Spacer()
            if let actionTitle = action {
                Button(actionTitle, action: onAction ?? {})
                    .font(.subheadline)
                    .foregroundColor(.red)
            }
        }
    }
}

// MARK: - Breach Row

struct BreachRowView: View {
    let breach: Breach

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: breach.habitType.systemImage)
                .font(.title3)
                .foregroundColor(Color(hex: breach.habitType.color))
                .frame(width: 44, height: 44)
                .background(Color(hex: breach.habitType.color).opacity(0.15))
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 4) {
                Text(breach.habitType.displayName)
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Text("\(breach.detectedAt.formatted(.relative(presentation: .named))) • \(breach.organizationName)")
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("-$\(String(format: "%.2f", breach.penaltyAmount))")
                    .font(.subheadline.bold())
                    .foregroundColor(.red)
                StatusBadge(status: breach.paymentStatus)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
    }
}

struct StatusBadge: View {
    let status: Breach.PaymentStatus

    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption2.bold())
            .foregroundColor(statusColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(statusColor.opacity(0.2))
            .cornerRadius(6)
    }

    var statusColor: Color {
        switch status {
        case .pending: return .orange
        case .charged: return .red
        case .failed: return .gray
        case .refunded: return .green
        }
    }
}

struct BreachDetailView: View {
    let breach: Breach
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 24) {
                    Image(systemName: breach.habitType.systemImage)
                        .font(.system(size: 64))
                        .foregroundColor(Color(hex: breach.habitType.color))
                        .padding(24)
                        .background(Color(hex: breach.habitType.color).opacity(0.15))
                        .clipShape(Circle())

                    VStack(spacing: 8) {
                        Text("Habit Broken")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                        Text(breach.habitType.displayName)
                            .font(.title3)
                            .foregroundColor(.gray)
                    }

                    VStack(spacing: 16) {
                        DetailRow(label: "Penalty", value: "$\(String(format: "%.2f", breach.penaltyAmount))")
                        DetailRow(label: "Donated to", value: breach.organizationName)
                        DetailRow(label: "Date", value: breach.detectedAt.formatted())
                        DetailRow(label: "Status", value: breach.paymentStatus.rawValue.capitalized)
                    }
                    .padding()
                    .background(Color.white.opacity(0.07))
                    .cornerRadius(16)

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Breach Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.red)
                }
            }
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .foregroundColor(.white)
                .bold()
        }
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int & 0xFF0000) >> 16) / 255
        let g = Double((int & 0x00FF00) >> 8) / 255
        let b = Double(int & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
