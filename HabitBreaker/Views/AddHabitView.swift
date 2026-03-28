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
    @State private var step = 0 // 0: type, 1: config, 2: org

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Progress
                    HStack(spacing: 6) {
                        ForEach(0..<3) { i in
                            Capsule()
                                .fill(i <= step ? Color.red : Color.gray.opacity(0.3))
                                .frame(height: 4)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 20)

                    // Steps
                    Group {
                        if step == 0 {
                            HabitTypeStep(selectedType: $selectedType)
                        } else if step == 1, let type = selectedType {
                            HabitConfigStep(
                                type: type,
                                penaltyAmount: $penaltyAmount,
                                dailyLimitMinutes: $dailyLimitMinutes,
                                bedtime: $bedtime,
                                showAppPicker: $showAppPicker,
                                activitySelection: $activitySelection
                            )
                        } else if step == 2 {
                            OrganizationStep(selectedOrgID: $selectedOrgID)
                        }
                    }

                    Spacer()

                    // Nav buttons
                    HStack(spacing: 12) {
                        if step > 0 {
                            Button("Back") {
                                withAnimation { step -= 1 }
                            }
                            .font(.headline)
                            .foregroundColor(.gray)
                            .frame(height: 52)
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(14)
                        }

                        Button(step < 2 ? "Next" : "Add Habit") {
                            UIImpactFeedbackGenerator(style: step < 2 ? .light : .heavy).impactOccurred()
                            if step < 2 {
                                withAnimation { step += 1 }
                            } else {
                                addHabit()
                            }
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(height: 52)
                        .frame(maxWidth: .infinity)
                        .background(canProceed ? Color.red : Color.gray.opacity(0.3))
                        .cornerRadius(14)
                        .disabled(!canProceed || isAdding)
                        .overlay {
                            if isAdding { ProgressView().tint(.white) }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.gray)
                }
            }
            .familyActivityPicker(isPresented: $showAppPicker, selection: $activitySelection)
        }
    }

    private var canProceed: Bool {
        switch step {
        case 0: return selectedType != nil
        case 1: return penaltyAmount >= 1
        case 2: return !selectedOrgID.isEmpty
        default: return false
        }
    }

    private var stepTitle: String {
        switch step {
        case 0: return "Choose Habit"
        case 1: return "Set Penalty"
        case 2: return "Choose Organization"
        default: return ""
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

// MARK: - Step 1: Habit Type Selection

struct HabitTypeStep: View {
    @Binding var selectedType: HabitType?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("What habit do you want to break?")
                    .font(.title3.bold())
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)

                ForEach(HabitType.allCases) { type in
                    HabitTypeRow(type: type, isSelected: selectedType == type) {
                        selectedType = type
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

struct HabitTypeRow: View {
    let type: HabitType
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                Image(systemName: type.systemImage)
                    .font(.title2)
                    .foregroundColor(Color(hex: type.color))
                    .frame(width: 50, height: 50)
                    .background(Color(hex: type.color).opacity(0.15))
                    .cornerRadius(14)

                VStack(alignment: .leading, spacing: 4) {
                    Text(type.displayName)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(type.description)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .lineLimit(2)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .red : .gray.opacity(0.4))
                    .font(.title3)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(isSelected ? 0.1 : 0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isSelected ? Color.red.opacity(0.5) : Color.clear, lineWidth: 1.5)
                    )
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

    let presets: [Double] = [5, 10, 25, 50, 100]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Set your financial stake")
                    .font(.title3.bold())
                    .foregroundColor(.white)

                // Amount presets
                VStack(alignment: .leading, spacing: 12) {
                    Text("Penalty per breach")
                        .font(.subheadline)
                        .foregroundColor(.gray)

                    HStack(spacing: 8) {
                        ForEach(presets, id: \.self) { preset in
                            Button("$\(Int(preset))") {
                                penaltyAmount = preset
                            }
                            .font(.subheadline.bold())
                            .foregroundColor(penaltyAmount == preset ? .white : .gray)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(penaltyAmount == preset ? Color.red : Color.white.opacity(0.08))
                            .cornerRadius(12)
                        }
                    }

                    Text("Custom: $\(String(format: "%.0f", penaltyAmount))")
                        .font(.headline)
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .center)

                    Slider(value: $penaltyAmount, in: 1...500, step: 1)
                        .tint(.red)

                    HStack {
                        Text("$1")
                        Spacer()
                        Text("$500")
                    }
                    .font(.caption)
                    .foregroundColor(.gray)
                }
                .padding(16)
                .background(Color.white.opacity(0.06))
                .cornerRadius(16)

                // Type-specific settings
                if type == .socialMedia || type == .impulseSpending {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(type == .socialMedia ? "Daily Limit" : "Apps to Monitor")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                            Spacer()
                            Button("Select Apps") {
                                showAppPicker = true
                            }
                            .font(.subheadline)
                            .foregroundColor(.red)
                        }

                        if type == .socialMedia {
                            HStack {
                                Text("\(Int(dailyLimitMinutes)) min/day")
                                    .foregroundColor(.white)
                                    .font(.headline)
                                Spacer()
                            }
                            Slider(value: $dailyLimitMinutes, in: 5...240, step: 5)
                                .tint(.red)
                        }

                        if !activitySelection.applicationTokens.isEmpty {
                            Text("\(activitySelection.applicationTokens.count) apps selected")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(16)
                }

                if type == .lateNightScreen {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Bedtime")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)

                        DatePicker("Bedtime", selection: $bedtime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(.wheel)
                            .colorScheme(.dark)
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(16)
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

// MARK: - Step 3: Organization

struct OrganizationStep: View {
    @Binding var selectedOrgID: String

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("Who should get your money?")
                    .font(.title3.bold())
                    .foregroundColor(.white)
                Text("Pick an organization you dislike.\nMake losing hurt.")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)

                ForEach(Organization.presets.filter { $0.id != "custom" }) { org in
                    OrgRow(org: org, isSelected: selectedOrgID == org.id) {
                        selectedOrgID = org.id
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

struct OrgRow: View {
    let org: Organization
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Image(systemName: org.logoName)
                    .font(.title3)
                    .foregroundColor(.purple)
                    .frame(width: 46, height: 46)
                    .background(Color.purple.opacity(0.15))
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 4) {
                    Text(org.name)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(org.description)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .red : .gray.opacity(0.4))
                    .font(.title3)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(isSelected ? 0.1 : 0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(isSelected ? Color.red.opacity(0.6) : Color.clear, lineWidth: 1.5)
                    )
            )
        }
    }
}
