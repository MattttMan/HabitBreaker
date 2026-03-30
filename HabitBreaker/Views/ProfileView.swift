import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @StateObject private var habitsVM = HabitsViewModel()
    @State private var showEditName = false
    @State private var showPaymentSetup = false
    @State private var showSignOutAlert = false
    @State private var newName = ""

    var user: AppUser? { appViewModel.currentUser }

    var body: some View {
        NavigationStack {
            ZStack {
                DS.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: DS.s32) {

                        // Identity header
                        VStack(spacing: DS.s16) {
                            AvatarView(name: user?.displayName ?? "?", size: 64)

                            VStack(spacing: DS.s4) {
                                Button {
                                    newName = user?.displayName ?? ""
                                    showEditName = true
                                } label: {
                                    HStack(spacing: DS.s6) {
                                        Text(user?.displayName ?? "Anonymous")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundColor(DS.textPrimary)
                                        Image(systemName: "pencil")
                                            .font(.system(size: 12))
                                            .foregroundColor(DS.textTertiary)
                                    }
                                }

                                if let joinDate = user?.joinedAt {
                                    Text("Since \(joinDate.formatted(.dateTime.month(.wide).year()))")
                                        .font(.system(size: 13))
                                        .foregroundColor(DS.textTertiary)
                                }
                            }
                        }
                        .padding(.top, DS.s24)

                        // Stats 2x2
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DS.s8) {
                            ProfileStatTile(
                                value: "$\(String(format: "%.2f", user?.totalDonated ?? 0))",
                                label: "Total donated"
                            )
                            ProfileStatTile(
                                value: "\(user?.totalBreaches ?? 0)",
                                label: "Total breaches"
                            )
                            ProfileStatTile(
                                value: "\(habitsVM.currentStreak)d",
                                label: "Current streak"
                            )
                            ProfileStatTile(
                                value: "\(user?.longestStreak ?? 0)d",
                                label: "Best streak"
                            )
                        }

                        // Settings groups
                        VStack(spacing: DS.s24) {
                            SettingsGroup(title: "Payment") {
                                SettingsRow(
                                    label: user?.hasPaymentMethod == true ? "Card on file" : "Add payment method",
                                    value: user?.hasPaymentMethod == true ? "Tap to update" : nil,
                                    icon: "creditcard",
                                    action: { showPaymentSetup = true }
                                )
                            }

                            SettingsGroup(title: "Privacy") {
                                SettingsToggleRow(
                                    label: "Show on leaderboard",
                                    icon: "eye",
                                    isOn: .init(
                                        get: { user?.isPublicOnLeaderboard ?? true },
                                        set: { _ in Task { await appViewModel.toggleLeaderboardVisibility() } }
                                    )
                                )
                            }

                            SettingsGroup(title: "Account") {
                                SettingsRow(
                                    label: "Sign out",
                                    value: nil,
                                    icon: "rectangle.portrait.and.arrow.right",
                                    isDestructive: true,
                                    action: { showSignOutAlert = true }
                                )
                            }
                        }

                        Spacer(minLength: DS.s48)
                    }
                    .padding(.horizontal, DS.s16)
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
        }
        .onAppear { habitsVM.loadLocalData() }
        .onReceive(NotificationCenter.default.publisher(for: .habitBreakerStatsDidChange)) { _ in
            habitsVM.loadLocalData()
        }
        .alert("Edit name", isPresented: $showEditName) {
            TextField("Display name", text: $newName)
            Button("Save") {
                guard !newName.isEmpty else { return }
                Task { await appViewModel.updateDisplayName(newName) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Sign out?", isPresented: $showSignOutAlert) {
            Button("Sign out", role: .destructive) { appViewModel.signOut() }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showPaymentSetup) {
            PaymentSetupView()
                .environmentObject(appViewModel)
                .presentationBackground(DS.bg)
        }
    }
}

// MARK: - Profile Stat Tile

struct ProfileStatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: DS.s4) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundColor(DS.textPrimary)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.6)
                .foregroundColor(DS.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DS.s20)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
        .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
    }
}

// MARK: - Settings Group

struct SettingsGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: DS.s8) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundColor(DS.textTertiary)
                .padding(.leading, DS.s4)

            VStack(spacing: 0) {
                content
            }
            .background(DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
            .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
        }
    }
}

struct SettingsRow: View {
    let label: String
    let value: String?
    let icon: String
    var isDestructive: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DS.s12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isDestructive ? DS.accent : DS.textSecondary)
                    .frame(width: 20)

                Text(label)
                    .font(.system(size: 15))
                    .foregroundColor(isDestructive ? DS.accent : DS.textPrimary)

                Spacer()

                if let val = value {
                    Text(val)
                        .font(.system(size: 14))
                        .foregroundColor(DS.textTertiary)
                }

                if !isDestructive {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(DS.textTertiary)
                }
            }
            .padding(.horizontal, DS.s16)
            .padding(.vertical, DS.s16)
        }
    }
}

struct SettingsToggleRow: View {
    let label: String
    let icon: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: DS.s12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(DS.textSecondary)
                .frame(width: 20)

            Text(label)
                .font(.system(size: 15))
                .foregroundColor(DS.textPrimary)

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(DS.blue)
        }
        .padding(.horizontal, DS.s16)
        .padding(.vertical, DS.s14)
    }
}

// MARK: - Payment Setup Sheet

struct PaymentSetupView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var isLoading = false
    @State private var isSuccess = false

    var body: some View {
        NavigationStack {
            ZStack {
                DS.bg.ignoresSafeArea()

                VStack(spacing: DS.s32) {
                    Spacer()

                    VStack(spacing: DS.s24) {
                        // Icon
                        ZStack {
                            Circle()
                                .fill(isSuccess ? DS.green.opacity(0.1) : DS.accent.opacity(0.1))
                                .frame(width: 72, height: 72)
                            Image(systemName: isSuccess ? "checkmark" : "creditcard")
                                .font(.system(size: 24, weight: .medium))
                                .foregroundColor(isSuccess ? DS.green : DS.accent)
                        }

                        VStack(spacing: DS.s8) {
                            Text(isSuccess ? "Card added" : "Add payment method")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(DS.textPrimary)

                            Text(isSuccess
                                ? "Penalties will be charged automatically when a habit is broken."
                                : "Your card is only charged when you break a habit. Powered by Stripe."
                            )
                            .font(.system(size: 15))
                            .foregroundColor(DS.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                            .padding(.horizontal, DS.s16)
                        }
                    }

                    if !isSuccess {
                        PrimaryButton(title: "Add Card Securely", isLoading: isLoading) {
                            Task {
                                isLoading = true
                                let ok = (try? await PaymentService.shared.setupPaymentMethod(
                                    customerID: appViewModel.currentUser?.stripeCustomerID ?? ""
                                )) ?? false
                                isLoading = false
                                if ok {
                                    appViewModel.updatePaymentMethod(hasPaymentMethod: true)
                                    isSuccess = true
                                }
                            }
                        }
                        .padding(.horizontal, DS.s24)
                    }

                    Spacer()
                }
            }
            .navigationTitle(isSuccess ? "" : "Payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isSuccess ? "Done" : "Cancel") { dismiss() }
                        .foregroundColor(DS.blue)
                }
            }
        }
    }
}

