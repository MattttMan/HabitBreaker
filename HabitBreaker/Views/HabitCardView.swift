import SwiftUI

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

    var body: some View {
        Button { showDetail = true } label: {
            VStack(spacing: 0) {
                // Header
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: habit.type.color).opacity(0.18))
                            .frame(width: 52, height: 52)
                        Image(systemName: habit.type.systemImage)
                            .font(.title2)
                            .foregroundColor(Color(hex: habit.type.color))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(habit.type.displayName)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text(habit.type.description)
                            .font(.caption)
                            .foregroundColor(.gray)
                            .lineLimit(1)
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
                    .tint(.red)
                }

                Divider()
                    .background(Color.white.opacity(0.1))
                    .padding(.vertical, 12)

                // Stats Row
                HStack {
                    HabitStat(
                        icon: "exclamationmark.triangle.fill",
                        value: "\(stats.breaches)",
                        label: "Breaches",
                        color: .orange
                    )
                    Spacer()
                    HabitStat(
                        icon: "dollarsign.circle.fill",
                        value: "$\(String(format: "%.0f", stats.donated))",
                        label: "Donated",
                        color: .red
                    )
                    Spacer()
                    HabitStat(
                        icon: "building.columns.fill",
                        value: org?.name.truncated(10) ?? "—",
                        label: "To",
                        color: .purple
                    )
                    Spacer()
                    HabitStat(
                        icon: "minus.circle.fill",
                        value: "$\(String(format: "%.0f", habit.penaltyAmount))",
                        label: "Per breach",
                        color: .gray
                    )
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(
                                habit.isActive
                                    ? Color(hex: habit.type.color).opacity(0.3)
                                    : Color.clear,
                                lineWidth: 1
                            )
                    )
            )
        }
        .sheet(isPresented: $showDetail) {
            HabitDetailView(habit: habit, habitsVM: habitsVM)
        }
    }
}

struct HabitStat: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)
            Text(value)
                .font(.caption.bold())
                .foregroundColor(.white)
                .lineLimit(1)
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
        }
    }
}

// MARK: - Habit Detail View

struct HabitDetailView: View {
    let habit: Habit
    @ObservedObject var habitsVM: HabitsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showDeleteAlert = false
    @State private var penaltyAmount: Double
    @State private var isActive: Bool

    init(habit: Habit, habitsVM: HabitsViewModel) {
        self.habit = habit
        self.habitsVM = habitsVM
        _penaltyAmount = State(initialValue: habit.penaltyAmount)
        _isActive = State(initialValue: habit.isActive)
    }

    private var org: Organization? {
        Organization.presets.first { $0.id == habit.organizationID }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Icon
                        ZStack {
                            Circle()
                                .fill(Color(hex: habit.type.color).opacity(0.18))
                                .frame(width: 80, height: 80)
                            Image(systemName: habit.type.systemImage)
                                .font(.system(size: 36))
                                .foregroundColor(Color(hex: habit.type.color))
                        }
                        .padding(.top, 16)

                        Text(habit.type.displayName)
                            .font(.title2.bold())
                            .foregroundColor(.white)

                        // Settings
                        VStack(spacing: 1) {
                            SettingRow {
                                Text("Status")
                                    .foregroundColor(.white)
                                Spacer()
                                Toggle("", isOn: $isActive)
                                    .tint(.red)
                                    .labelsHidden()
                            }

                            SettingRow {
                                Text("Penalty per breach")
                                    .foregroundColor(.white)
                                Spacer()
                                Text("$\(String(format: "%.2f", penaltyAmount))")
                                    .foregroundColor(.red)
                                    .bold()
                            }

                            if let org {
                                SettingRow {
                                    Text("Donating to")
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text(org.name)
                                        .foregroundColor(.gray)
                                        .lineLimit(1)
                                }
                            }
                        }
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)

                        // Penalty Slider
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Adjust Penalty")
                                .font(.headline)
                                .foregroundColor(.white)

                            HStack {
                                Text("$1")
                                    .foregroundColor(.gray)
                                    .font(.caption)
                                Slider(value: $penaltyAmount, in: 1...500, step: 1)
                                    .tint(.red)
                                Text("$500")
                                    .foregroundColor(.gray)
                                    .font(.caption)
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)

                        // Save Button
                        Button {
                            Task {
                                var updated = habit
                                updated.penaltyAmount = penaltyAmount
                                updated.isActive = isActive
                                await habitsVM.updateHabit(updated)
                                dismiss()
                            }
                        } label: {
                            Text("Save Changes")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.red)
                                .cornerRadius(14)
                        }

                        // Delete Button
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            Text("Remove Habit")
                                .font(.subheadline)
                                .foregroundColor(.red.opacity(0.7))
                        }
                        .padding(.bottom, 32)
                    }
                    .padding(.horizontal, 20)
                }
            }
            .navigationTitle("Habit Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.red)
                }
            }
            .alert("Remove Habit?", isPresented: $showDeleteAlert) {
                Button("Remove", role: .destructive) {
                    Task {
                        await habitsVM.deleteHabit(habit)
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will stop monitoring \(habit.type.displayName). Your breach history will be kept.")
            }
        }
    }
}

struct SettingRow<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        HStack {
            content
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

extension String {
    func truncated(_ maxLength: Int) -> String {
        count > maxLength ? String(prefix(maxLength)) + "…" : self
    }
}
