import SwiftUI
import FamilyControls

struct AddHabitView: View {
    @ObservedObject var habitsVM: HabitsViewModel
    @Environment(\.dismiss) var dismiss

    @State private var selectedType: HabitType?
    @State private var penaltyAmount: Double = 10.0
    @State private var selectedOrgID: String = Organization.presets.first?.id ?? ""
    @State private var dailyLimitMinutes: Double = 30
    @State private var bedtime = Calendar.current.date(from: DateComponents(hour: 23, minute: 0)) ?? Date()
    @State private var showAppPicker = false
    @State private var activitySelection = FamilyActivitySelection()
    @State private var isAdding = false
    @State private var step = 0

    private let penaltyPresets: [Double] = [5, 10, 25, 50, 100]

    var body: some View {
        NavigationStack {
            ZStack {
                DS.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Step indicator
                    StepIndicator(current: step, total: 3)
                        .padding(.horizontal, DS.s16)
                        .padding(.vertical, DS.s16)

                    HairlineDivider()

                    // Content
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: DS.s24) {
                            // Step header
                            Text(stepSubtitle)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(DS.textPrimary)
                                .padding(.horizontal, DS.s16)
                                .padding(.top, DS.s24)

                            if step == 0 { HabitTypeStep(selectedType: $selectedType) }
                            if step == 1, let type = selectedType { HabitConfigStep(type: type, penaltyAmount: $penaltyAmount, dailyLimitMinutes: $dailyLimitMinutes, bedtime: $bedtime, showAppPicker: $showAppPicker, activitySelection: $activitySelection, presets: penaltyPresets) }
                            if step == 2 { OrganizationStep(selectedOrgID: $selectedOrgID) }
                        }
                        .padding(.bottom, DS.s32)
                    }

                    // Navigation footer
                    VStack(spacing: DS.s12) {
                        HairlineDivider()
                        HStack(spacing: DS.s12) {
                            if step > 0 {
                                GhostButton(title: "Back") {
                                    withAnimation { step -= 1 }
                                }
                            }
                            PrimaryButton(title: step < 2 ? "Continue" : "Add Habit", isLoading: isAdding) {
                                UIImpactFeedbackGenerator(style: step < 2 ? .light : .heavy).impactOccurred()
                                if step < 2 { withAnimation { step += 1 } }
                                else { addHabit() }
                            }
                        }
                        .padding(.horizontal, DS.s16)
                        .padding(.bottom, DS.s32)
                        .disabled(!canProceed)
                        .opacity(canProceed ? 1 : 0.4)
                    }
                }
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(DS.textSecondary)
                }
            }
            .familyActivityPicker(isPresented: $showAppPicker, selection: $activitySelection)
        }
    }

    private var stepTitle: String {
        ["Choose Habit", "Set Penalty", "Choose Organization"][step]
    }
    private var stepSubtitle: String {
        ["What do you want to stop?", "How much will you lose?", "Where does the money go?"][step]
    }
    private var canProceed: Bool {
        switch step {
        case 0: return selectedType != nil
        case 1: return penaltyAmount >= 1
        case 2: return !selectedOrgID.isEmpty
        default: return false
        }
    }

    private func addHabit() {
        guard let type = selectedType else { return }
        isAdding = true
        Task {
            await habitsVM.addHabit(
                type: type,
                penaltyAmount: penaltyAmount,
                organizationID: selectedOrgID,
                dailyLimitMinutes: Int(dailyLimitMinutes),
                bedtime: bedtime,
                screenTimeSelection: activitySelection.applicationTokens.isEmpty ? nil : activitySelection
            )
            isAdding = false
            dismiss()
        }
    }
}

// MARK: - Step Indicator

struct StepIndicator: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: DS.s8) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i <= current ? DS.blue : DS.border)
                    .frame(height: 3)
                    .animation(.easeInOut(duration: 0.25), value: current)
            }
        }
    }
}

// MARK: - Step 1: Choose Habit

struct HabitTypeStep: View {
    @Binding var selectedType: HabitType?

    var body: some View {
        VStack(spacing: DS.s8) {
            ForEach(HabitType.allCases) { type in
                HabitTypeRow(type: type, isSelected: selectedType == type) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    selectedType = type
                }
                .padding(.horizontal, DS.s16)
            }
        }
    }
}

struct HabitTypeRow: View {
    let type: HabitType
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: DS.s14) {
                // Left color stripe + icon
                HStack(spacing: DS.s10) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(DS.habitColor(type))
                        .frame(width: 3, height: 36)

                    Image(systemName: type.systemImage)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(DS.habitColor(type))
                        .frame(width: 22)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(type.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(DS.textPrimary)
                    Text(type.description)
                        .font(.system(size: 12))
                        .foregroundColor(DS.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(isSelected ? DS.blue : DS.surfaceHigh)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(.horizontal, DS.s14)
            .padding(.vertical, DS.s14)
            .background(DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
            .overlay(
                RoundedRectangle(cornerRadius: DS.rLg)
                    .stroke(isSelected ? DS.blue.opacity(0.5) : DS.border, lineWidth: 1)
            )
        }
    }
}

// MARK: - Step 2: Config

struct HabitConfigStep: View {
    let type: HabitType
    @Binding var penaltyAmount: Double
    @Binding var dailyLimitMinutes: Double
    @Binding var bedtime: Date
    @Binding var showAppPicker: Bool
    @Binding var activitySelection: FamilyActivitySelection
    let presets: [Double]

    var body: some View {
        VStack(spacing: DS.s16) {
            // Penalty presets
            VStack(alignment: .leading, spacing: DS.s12) {
                HStack {
                    Text("Penalty")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DS.textSecondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                    Spacer()
                    Text("$\(String(format: "%.0f", penaltyAmount))")
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundColor(DS.accent)
                        .monospacedDigit()
                }

                // Preset buttons
                HStack(spacing: DS.s8) {
                    ForEach(presets, id: \.self) { p in
                        Button("$\(Int(p))") { penaltyAmount = p }
                            .font(.system(size: 14, weight: penaltyAmount == p ? .bold : .regular))
                            .foregroundColor(penaltyAmount == p ? DS.bg : DS.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(penaltyAmount == p ? DS.accent : DS.surfaceHigh)
                            .cornerRadius(DS.rMd)
                            .overlay(RoundedRectangle(cornerRadius: DS.rMd).stroke(DS.border, lineWidth: penaltyAmount == p ? 0 : 1))
                    }
                }

                Slider(value: $penaltyAmount, in: 1...500, step: 1)
                    .tint(DS.blue)

                HStack {
                    Text("$1").font(.system(size: 11)).foregroundColor(DS.textTertiary)
                    Spacer()
                    Text("$500").font(.system(size: 11)).foregroundColor(DS.textTertiary)
                }
            }
            .padding(DS.s16)
            .background(DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
            .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
            .padding(.horizontal, DS.s16)

            // Type-specific settings
            if type == .socialMedia || type == .impulseSpending {
                VStack(alignment: .leading, spacing: DS.s12) {
                    HStack {
                        Text(type == .socialMedia ? "Daily limit" : "Apps to monitor")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(DS.textSecondary)
                            .textCase(.uppercase)
                            .tracking(0.5)
                        Spacer()
                        Button("Select Apps") { showAppPicker = true }
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(DS.accent)
                    }

                    if type == .socialMedia {
                        HStack {
                            Text("\(Int(dailyLimitMinutes)) min/day")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(DS.textPrimary)
                            Spacer()
                        }
                        Slider(value: $dailyLimitMinutes, in: 5...240, step: 5)
                            .tint(DS.blue)
                    }

                    if !activitySelection.applicationTokens.isEmpty {
                        Text("\(activitySelection.applicationTokens.count) app\(activitySelection.applicationTokens.count == 1 ? "" : "s") selected")
                            .font(.system(size: 13))
                            .foregroundColor(DS.green)
                    }
                }
                .padding(DS.s16)
                .background(DS.surface)
                .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
                .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
                .padding(.horizontal, DS.s16)
            }

            if type == .lateNightScreen {
                VStack(alignment: .leading, spacing: DS.s12) {
                    Text("Bedtime")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DS.textSecondary)
                        .textCase(.uppercase)
                        .tracking(0.5)

                    DatePicker("", selection: $bedtime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .colorScheme(.dark)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                }
                .padding(DS.s16)
                .background(DS.surface)
                .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
                .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
                .padding(.horizontal, DS.s16)
            }
        }
    }
}

// MARK: - Step 3: Organization

struct OrganizationStep: View {
    @Binding var selectedOrgID: String

    var body: some View {
        VStack(spacing: DS.s8) {
            ForEach(Organization.presets.filter { $0.id != "custom" }) { org in
                OrgRow(org: org, isSelected: selectedOrgID == org.id) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    selectedOrgID = org.id
                }
                .padding(.horizontal, DS.s16)
            }
        }
    }
}

struct OrgRow: View {
    let org: Organization
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: DS.s12) {
                Image(systemName: org.logoName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(DS.textSecondary)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(org.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(DS.textPrimary)
                    Text(org.description)
                        .font(.system(size: 12))
                        .foregroundColor(DS.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(isSelected ? DS.blue : DS.surfaceHigh)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(.horizontal, DS.s14)
            .padding(.vertical, DS.s12)
            .background(DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
            .overlay(
                RoundedRectangle(cornerRadius: DS.rLg)
                    .stroke(isSelected ? DS.blue.opacity(0.5) : DS.border, lineWidth: 1)
            )
        }
    }
}

