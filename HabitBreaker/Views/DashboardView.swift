import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @StateObject private var habitsVM = HabitsViewModel()
    @StateObject private var screenTime = ScreenTimeService.shared
    @State private var showAddHabit = false
    @State private var selectedBreach: Breach?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                DS.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: DS.s24) {

                        // Permission banner (only shown if needed)
                        if screenTime.authorizationStatus != .authorized && !habitsVM.habits.isEmpty {
                            PermissionBanner {
                                Task { await screenTime.requestAuthorization() }
                            }
                            .padding(.horizontal, DS.s16)
                            .padding(.top, DS.s8)
                        }

                        // Stats strip
                        StatsStripView(
                            donated: habitsVM.totalDonated,
                            streak: habitsVM.currentStreak,
                            active: habitsVM.habits.filter(\.isActive).count
                        )
                        .padding(.horizontal, DS.s16)
                        .padding(.top, DS.s8)

                        // Habits section
                        VStack(spacing: DS.s12) {
                            DSectionHeader(title: "Active Habits", action: "Add") {
                                showAddHabit = true
                            }
                            .padding(.horizontal, DS.s16)

                            if habitsVM.habits.isEmpty {
                                EmptyHabitsCard { showAddHabit = true }
                                    .padding(.horizontal, DS.s16)
                            } else {
                                VStack(spacing: DS.s8) {
                                    ForEach(habitsVM.habits) { habit in
                                        HabitCardView(habit: habit, habitsVM: habitsVM)
                                            .padding(.horizontal, DS.s16)
                                    }
                                }
                            }
                        }

                        // Recent breaches section
                        if !habitsVM.breaches.isEmpty {
                            VStack(spacing: DS.s12) {
                                DSectionHeader(title: "Recent Breaches")
                                    .padding(.horizontal, DS.s16)

                                VStack(spacing: 1) {
                                    ForEach(habitsVM.breaches.prefix(5)) { breach in
                                        BreachRowView(breach: breach)
                                            .contentShape(Rectangle())
                                            .onTapGesture { selectedBreach = breach }
                                        if breach.id != habitsVM.breaches.prefix(5).last?.id {
                                            HairlineDivider().padding(.horizontal, DS.s16)
                                        }
                                    }
                                }
                                .background(DS.surface)
                                .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
                                .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
                                .padding(.horizontal, DS.s16)
                            }
                        }

                        // Simulate breach — DEBUG only
                        #if DEBUG
                        if !habitsVM.habits.isEmpty {
                            SimulateBreachButton(habits: habitsVM.habits) {
                                habitsVM.loadLocalData()
                            }
                            .padding(.horizontal, DS.s16)
                        }
                        #endif

                        Spacer(minLength: DS.s48)
                    }
                    .padding(.top, DS.s8)
                }
            }
            .navigationTitle("HabitBreaker")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddHabit = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(DS.blue)
                    }
                }
            }
            .sheet(isPresented: $showAddHabit) {
                AddHabitView(habitsVM: habitsVM)
                    .onDisappear { habitsVM.loadLocalData() }
                    .presentationBackground(DS.bg)
            }
            .sheet(item: $selectedBreach) {
                BreachDetailView(breach: $0)
                    .presentationBackground(DS.bg)
            }
        }
        .onAppear {
            habitsVM.loadHabitsFromLocal()
            habitsVM.loadLocalData()
            if let userID = UserDefaults.appGroup.string(forKey: "userID") {
                Task { await habitsVM.fetchFromFirestore(userID: userID) }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .habitBreakerStatsDidChange)) { _ in
            habitsVM.loadLocalData()
        }
    }
}

// MARK: - Stats Strip

struct StatsStripView: View {
    let donated: Double
    let streak: Int
    let active: Int

    var body: some View {
        SurfaceCard {
            HStack(spacing: 0) {
                StatLabel(
                    value: "$\(Int(donated))",
                    label: "Donated",
                    valueColor: donated > 0 ? DS.accent : DS.textPrimary
                )
                .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(DS.border)
                    .frame(width: 1, height: 32)

                StatLabel(
                    value: "\(streak)d",
                    label: "Streak",
                    valueColor: streak > 0 ? DS.green : DS.textPrimary
                )
                .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(DS.border)
                    .frame(width: 1, height: 32)

                StatLabel(
                    value: "\(active)",
                    label: "Tracked",
                    valueColor: DS.textPrimary
                )
                .frame(maxWidth: .infinity)
            }
            .padding(.vertical, DS.s20)
        }
    }
}

// MARK: - Permission Banner

struct PermissionBanner: View {
    let onGrant: () -> Void

    var body: some View {
        HStack(spacing: DS.s12) {
            Image(systemName: "shield.slash")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(DS.amber)

            Text("Screen Time access needed")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(DS.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 0)

            Button("Grant", action: onGrant)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(DS.bg)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(DS.amber)
                .cornerRadius(DS.rSm)
        }
        .padding(DS.s12)
        .background(DS.amber.opacity(0.08))
        .overlay(RoundedRectangle(cornerRadius: DS.rMd).stroke(DS.amber.opacity(0.2), lineWidth: 1))
        .cornerRadius(DS.rMd)
    }
}

// MARK: - Empty State

struct EmptyHabitsCard: View {
    let onAdd: () -> Void

    var body: some View {
        SurfaceCard {
            VStack(spacing: DS.s16) {
                Image(systemName: "shield.slash")
                    .font(.system(size: 32, weight: .light))
                    .foregroundColor(DS.textTertiary)
                    .padding(.top, DS.s24)

                VStack(spacing: DS.s8) {
                    Text("No habits tracked")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(DS.textPrimary)

                    Text("Add your first habit and set a financial\nstake to hold yourself accountable.")
                        .font(.system(size: 14))
                        .foregroundColor(DS.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                Button(action: onAdd) {
                    Text("Add Habit")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(DS.blue)
                        .cornerRadius(DS.rMd)
                }
                .padding(.horizontal, DS.s24)
                .padding(.bottom, DS.s24)
            }
        }
    }
}

// MARK: - Breach Row (flat, grouped style)

struct BreachRowView: View {
    let breach: Breach

    var body: some View {
        HStack(spacing: DS.s12) {
            // Color dot
            Circle()
                .fill(DS.habitColor(breach.habitType))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 3) {
                Text(breach.habitType.displayName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(DS.textPrimary)

                Text(breach.detectedAt.formatted(.relative(presentation: .named)))
                    .font(.system(size: 12))
                    .foregroundColor(DS.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text("-$\(String(format: "%.2f", breach.penaltyAmount))")
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundColor(DS.accent)
                    .monospacedDigit()

                Text(breach.paymentStatus.rawValue)
                    .font(.system(size: 11))
                    .foregroundColor(statusColor(breach.paymentStatus))
            }
        }
        .padding(.horizontal, DS.s16)
        .padding(.vertical, DS.s14)
    }

    func statusColor(_ s: Breach.PaymentStatus) -> Color {
        switch s {
        case .charged: return DS.accent
        case .pending: return DS.amber
        case .failed:  return DS.textSecondary
        case .refunded: return DS.green
        }
    }
}

// MARK: - Breach Detail

struct BreachDetailView: View {
    let breach: Breach
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                DS.bg.ignoresSafeArea()
                VStack(spacing: DS.s24) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(DS.habitColor(breach.habitType).opacity(0.1))
                            .frame(width: 72, height: 72)
                        Image(systemName: breach.habitType.systemImage)
                            .font(.system(size: 28, weight: .medium))
                            .foregroundColor(DS.habitColor(breach.habitType))
                    }
                    .padding(.top, DS.s32)

                    VStack(spacing: DS.s4) {
                        Text(breach.habitType.displayName)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(DS.textPrimary)
                        Text("Habit Breach")
                            .font(.system(size: 14))
                            .foregroundColor(DS.textSecondary)
                    }

                    SurfaceCard {
                        VStack(spacing: 0) {
                            DetailRow(label: "Penalty", value: "$\(String(format: "%.2f", breach.penaltyAmount))")
                            HairlineDivider()
                            DetailRow(label: "Organization", value: breach.organizationName)
                            HairlineDivider()
                            DetailRow(label: "Date", value: breach.detectedAt.formatted(.dateTime.month().day().hour().minute()))
                            HairlineDivider()
                            DetailRow(label: "Status", value: breach.paymentStatus.rawValue.capitalized)
                        }
                    }
                    .padding(.horizontal, DS.s16)

                    Spacer()
                }
            }
            .navigationTitle("Breach Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(DS.blue)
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
                .font(.system(size: 14))
                .foregroundColor(DS.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(DS.textPrimary)
        }
        .padding(.horizontal, DS.s16)
        .padding(.vertical, DS.s14)
    }
}

// MARK: - Simulate Breach (DEBUG only)

#if DEBUG
struct SimulateBreachButton: View {
    let habits: [Habit]
    let onComplete: () -> Void
    @State private var isSimulating = false
    @State private var showPicker = false

    var body: some View {
        VStack(spacing: DS.s4) {
            Button {
                showPicker = true
            } label: {
                HStack(spacing: DS.s8) {
                    if isSimulating {
                        ProgressView().tint(DS.textSecondary).scaleEffect(0.75)
                    } else {
                        Image(systemName: "bolt")
                            .font(.system(size: 13, weight: .medium))
                    }
                    Text(isSimulating ? "Simulating…" : "Simulate Breach")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(DS.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(DS.surfaceHigh)
                .overlay(RoundedRectangle(cornerRadius: DS.rMd).stroke(DS.border, lineWidth: 1))
                .cornerRadius(DS.rMd)
            }
            .disabled(isSimulating)

            Text("DEBUG")
                .font(.system(size: 9, weight: .semibold))
                .tracking(1.2)
                .foregroundColor(DS.textTertiary)
        }
        .confirmationDialog("Simulate which habit?", isPresented: $showPicker, titleVisibility: .visible) {
            ForEach(habits) { habit in
                Button(habit.type.displayName) { simulate(habit: habit) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func simulate(habit: Habit) {
        isSimulating = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task {
            await HabitMonitorService.shared.handleBreach(habitID: habit.id, habitType: habit.type)
            isSimulating = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            onComplete()
        }
    }
}
#endif

