import SwiftUI

// MARK: - Habit Card

struct HabitCardView: View {
    let habit: Habit
    @ObservedObject var habitsVM: HabitsViewModel
    @State private var showDetail = false

    private var org: Organization? {
        Organization.presets.first { $0.id == habit.organizationID }
    }
    private var stats: (breaches: Int, donated: Double) {
        habitsVM.stats(for: habit.type)
    }
    private var color: Color { DS.habitColor(habit.type) }

    var body: some View {
        Button { showDetail = true } label: {
            HStack(spacing: 0) {
                // Left color stripe
                RoundedRectangle(cornerRadius: 2)
                    .fill(habit.isActive ? color : DS.textTertiary)
                    .frame(width: 3)
                    .padding(.vertical, DS.s12)
                    .padding(.leading, DS.s12)

                VStack(spacing: 0) {
                    // Top row: icon + name + toggle
                    HStack(spacing: DS.s12) {
                        Image(systemName: habit.type.systemImage)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(habit.isActive ? color : DS.textTertiary)
                            .frame(width: 22)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(habit.type.displayName)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(habit.isActive ? DS.textPrimary : DS.textSecondary)
                                .lineLimit(1)

                            if let orgName = org?.name {
                                Text("→ \(orgName)")
                                    .font(.system(size: 11))
                                    .foregroundColor(DS.textTertiary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        Toggle("", isOn: .init(
                            get: { habit.isActive },
                            set: { _ in
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                Task { await habitsVM.toggleHabit(habit) }
                            }
                        ))
                        .labelsHidden()
                        .tint(DS.blue)
                        .scaleEffect(0.85)
                    }
                    .padding(.horizontal, DS.s12)
                    .padding(.top, DS.s12)

                    // Divider
                    HairlineDivider()
                        .padding(.horizontal, DS.s12)
                        .padding(.top, DS.s12)

                    // Bottom stats row — 3 metrics, no truncation issues
                    HStack(spacing: 0) {
                        MiniStat(value: "\(stats.breaches)", label: "Breaches")
                        Rectangle().fill(DS.border).frame(width: 1, height: 24)
                        MiniStat(value: "$\(String(format: "%.0f", stats.donated))", label: "Donated")
                        Rectangle().fill(DS.border).frame(width: 1, height: 24)
                        MiniStat(value: "$\(String(format: "%.0f", habit.penaltyAmount))", label: "Per breach")
                    }
                    .padding(.vertical, DS.s12)
                    .padding(.horizontal, DS.s8)
                }
            }
        }
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
        .overlay(
            RoundedRectangle(cornerRadius: DS.rLg)
                .stroke(DS.border, lineWidth: 1)
        )
        .sheet(isPresented: $showDetail) {
            HabitDetailView(habit: habit, habitsVM: habitsVM)
                .presentationBackground(DS.bg)
        }
    }
}

// MARK: - Mini Stat (inside card bottom row)

struct MiniStat: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(DS.textPrimary)
                .monospacedDigit()
                .lineLimit(1)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(DS.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Habit Detail Sheet

struct HabitDetailView: View {
    let habit: Habit
    @ObservedObject var habitsVM: HabitsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showDeleteAlert = false
    @State private var penaltyAmount: Double
    @State private var isActive: Bool

    private var org: Organization? {
        Organization.presets.first { $0.id == habit.organizationID }
    }

    init(habit: Habit, habitsVM: HabitsViewModel) {
        self.habit = habit
        self.habitsVM = habitsVM
        _penaltyAmount = State(initialValue: habit.penaltyAmount)
        _isActive = State(initialValue: habit.isActive)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DS.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: DS.s24) {

                        // Header
                        HStack(spacing: DS.s12) {
                            Image(systemName: habit.type.systemImage)
                                .font(.system(size: 22, weight: .medium))
                                .foregroundColor(DS.habitColor(habit.type))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(habit.type.displayName)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(DS.textPrimary)
                                Text(habit.type.description)
                                    .font(.system(size: 13))
                                    .foregroundColor(DS.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(DS.s16)
                        .background(DS.surface)
                        .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
                        .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))

                        // Settings
                        SurfaceCard {
                            VStack(spacing: 0) {
                                HStack {
                                    Text("Active")
                                        .font(.system(size: 15))
                                        .foregroundColor(DS.textPrimary)
                                    Spacer()
                                    Toggle("", isOn: $isActive)
                                        .labelsHidden()
                                        .tint(DS.blue)
                                }
                                .padding(DS.s16)
                                HairlineDivider()
                                HStack {
                                    Text("Organization")
                                        .font(.system(size: 15))
                                        .foregroundColor(DS.textPrimary)
                                    Spacer()
                                    Text(org?.name ?? "—")
                                        .font(.system(size: 15))
                                        .foregroundColor(DS.textSecondary)
                                        .lineLimit(1)
                                }
                                .padding(DS.s16)
                            }
                        }

                        // Penalty slider
                        VStack(alignment: .leading, spacing: DS.s16) {
                            HStack {
                                Text("Penalty per breach")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(DS.textPrimary)
                                Spacer()
                                Text("$\(String(format: "%.0f", penaltyAmount))")
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .foregroundColor(DS.accent)
                                    .monospacedDigit()
                            }

                            Slider(value: $penaltyAmount, in: 1...500, step: 1)
                                .tint(DS.blue)

                            HStack {
                                Text("$1").foregroundColor(DS.textTertiary)
                                Spacer()
                                Text("$500").foregroundColor(DS.textTertiary)
                            }
                            .font(.system(size: 12))
                        }
                        .padding(DS.s16)
                        .background(DS.surface)
                        .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
                        .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))

                        // Save
                        PrimaryButton(title: "Save Changes") {
                            Task {
                                var updated = habit
                                updated.penaltyAmount = penaltyAmount
                                updated.isActive = isActive
                                await habitsVM.updateHabit(updated)
                                dismiss()
                            }
                        }

                        // Remove
                        Button("Remove Habit", role: .destructive) {
                            showDeleteAlert = true
                        }
                        .font(.system(size: 14))
                        .foregroundColor(DS.textSecondary)
                        .padding(.bottom, DS.s32)
                    }
                    .padding(.horizontal, DS.s16)
                    .padding(.top, DS.s16)
                }
            }
            .navigationTitle("Habit Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(DS.blue)
                }
            }
            .alert("Remove Habit?", isPresented: $showDeleteAlert) {
                Button("Remove", role: .destructive) {
                    Task { await habitsVM.deleteHabit(habit); dismiss() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Monitoring will stop. Breach history is kept.")
            }
        }
    }
}

