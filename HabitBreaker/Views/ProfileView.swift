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
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Profile Header
                        VStack(spacing: 12) {
                            AvatarView(name: user?.displayName ?? "?", size: 80)

                            VStack(spacing: 4) {
                                Text(user?.displayName ?? "Anonymous")
                                    .font(.title2.bold())
                                    .foregroundColor(.white)

                                Text("Member since \(user?.joinedAt.formatted(.dateTime.month().year()) ?? "—")")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }

                            Button("Edit Name") { showEditName = true }
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        .padding(.top, 16)

                        // Stats
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ProfileStatCard(
                                title: "Total Donated",
                                value: "$\(String(format: "%.2f", user?.totalDonated ?? 0))",
                                icon: "dollarsign.circle.fill",
                                color: .red
                            )
                            ProfileStatCard(
                                title: "Total Breaches",
                                value: "\(user?.totalBreaches ?? 0)",
                                icon: "exclamationmark.triangle.fill",
                                color: .orange
                            )
                            ProfileStatCard(
                                title: "Current Streak",
                                value: "\(habitsVM.currentStreak) days",
                                icon: "flame.fill",
                                color: .yellow
                            )
                            ProfileStatCard(
                                title: "Best Streak",
                                value: "\(user?.longestStreak ?? 0) days",
                                icon: "trophy.fill",
                                color: .green
                            )
                        }

                        // Settings Sections
                        VStack(spacing: 1) {
                            SectionTitle("Payment")

                            SettingsItem(
                                icon: "creditcard.fill",
                                iconColor: .green,
                                title: appViewModel.currentUser?.hasPaymentMethod == true
                                    ? "Card ending in ****"
                                    : "Add Payment Method",
                                subtitle: appViewModel.currentUser?.hasPaymentMethod == true
                                    ? "Tap to update"
                                    : "Required for penalties",
                                action: { showPaymentSetup = true }
                            )
                        }

                        VStack(spacing: 1) {
                            SectionTitle("Privacy")

                            ToggleSettingsItem(
                                icon: "chart.bar.fill",
                                iconColor: .blue,
                                title: "Show on Leaderboard",
                                subtitle: "Your stats are visible publicly",
                                isOn: .init(
                                    get: { user?.isPublicOnLeaderboard ?? true },
                                    set: { _ in Task { await appViewModel.toggleLeaderboardVisibility() } }
                                )
                            )
                        }

                        VStack(spacing: 1) {
                            SectionTitle("Account")

                            SettingsItem(
                                icon: "arrow.right.square.fill",
                                iconColor: .red,
                                title: "Sign Out",
                                subtitle: nil,
                                action: { showSignOutAlert = true }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark)
        }
        .onAppear {
            habitsVM.loadLocalData()
        }
        .alert("Edit Name", isPresented: $showEditName) {
            TextField("Display name", text: $newName)
            Button("Save") {
                Task { await appViewModel.updateDisplayName(newName) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This name appears on the leaderboard.")
        }
        .alert("Sign Out?", isPresented: $showSignOutAlert) {
            Button("Sign Out", role: .destructive) {
                appViewModel.signOut()
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showPaymentSetup) {
            PaymentSetupView()
        }
    }
}

// MARK: - Profile Stat Card

struct ProfileStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.title3.bold())
                .foregroundColor(.white)

            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }
}

// MARK: - Settings Item

struct SectionTitle: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.footnote.bold())
            .foregroundColor(.gray)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
    }
}

struct SettingsItem: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(iconColor)
                    .frame(width: 36, height: 36)
                    .background(iconColor.opacity(0.15))
                    .cornerRadius(10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundColor(.white)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(14)
            .background(Color.white.opacity(0.06))
            .cornerRadius(14)
        }
    }
}

struct ToggleSettingsItem: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String?
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(iconColor)
                .frame(width: 36, height: 36)
                .background(iconColor.opacity(0.15))
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(.white)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(.red)
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
    }
}

// MARK: - Payment Setup View

struct PaymentSetupView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var isLoading = false
    @State private var isSuccess = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 32) {
                    Spacer()

                    Image(systemName: "creditcard.fill")
                        .font(.system(size: 64))
                        .foregroundColor(isSuccess ? .green : .red)

                    VStack(spacing: 8) {
                        Text(isSuccess ? "Card Added!" : "Add Payment Method")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                        Text(isSuccess
                            ? "Your card is ready. Penalties will be charged automatically."
                            : "Your card will only be charged when you break a habit. Powered by Stripe."
                        )
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    }

                    if !isSuccess {
                        Button {
                            Task {
                                isLoading = true
                                let success = (try? await PaymentService.shared.setupPaymentMethod(
                                    customerID: appViewModel.currentUser?.stripeCustomerID ?? ""
                                )) ?? false
                                isLoading = false
                                if success {
                                    var user = appViewModel.currentUser!
                                    user.hasPaymentMethod = true
                                    // appViewModel.currentUser = user
                                    isSuccess = true
                                }
                            }
                        } label: {
                            HStack {
                                if isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "lock.fill")
                                    Text("Add Card Securely")
                                }
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.red)
                            .cornerRadius(16)
                        }
                        .disabled(isLoading)
                        .padding(.horizontal, 24)
                    }

                    Spacer()
                }
            }
            .navigationTitle("Payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isSuccess ? "Done" : "Cancel") { dismiss() }
                        .foregroundColor(.red)
                }
            }
        }
    }
}
