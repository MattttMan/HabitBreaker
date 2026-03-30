import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var page = 0
    @State private var isSigningIn = false

    var body: some View {
        ZStack {
            DS.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Pages
                TabView(selection: $page) {
                    OnboardPage1().tag(0)
                    OnboardPage2().tag(1)
                    OnboardPage3().tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.35), value: page)

                // Page dots
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Capsule()
                            .fill(i == page ? DS.textPrimary : DS.textTertiary)
                            .frame(width: i == page ? 20 : 6, height: 6)
                            .animation(.easeInOut(duration: 0.25), value: page)
                    }
                }
                .padding(.bottom, DS.s24)

                // CTA
                VStack(spacing: DS.s12) {
                    if page < 2 {
                        PrimaryButton(title: "Continue") {
                            withAnimation { page += 1 }
                        }
                    } else {
                        Button {
                            Task {
                                isSigningIn = true
                                await appViewModel.signInWithApple()
                                appViewModel.completeOnboarding()
                                isSigningIn = false
                            }
                        } label: {
                            HStack(spacing: DS.s8) {
                                if isSigningIn {
                                    ProgressView().tint(DS.bg).scaleEffect(0.8)
                                } else {
                                    Image(systemName: "apple.logo")
                                        .font(.system(size: 17, weight: .medium))
                                    Text("Continue with Apple")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                            }
                            .foregroundColor(DS.bg)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(DS.textPrimary)
                            .cornerRadius(DS.rLg)
                        }
                        .disabled(isSigningIn)

                        Button {
                            Task {
                                isSigningIn = true
                                await appViewModel.signInWithGoogle()
                                appViewModel.completeOnboarding()
                                isSigningIn = false
                            }
                        } label: {
                            HStack(spacing: DS.s8) {
                                Image(systemName: "globe")
                                    .font(.system(size: 16, weight: .medium))
                                Text("Continue with Google")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundColor(DS.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(DS.surfaceHigh)
                            .overlay(RoundedRectangle(cornerRadius: DS.rLg).stroke(DS.border, lineWidth: 1))
                            .cornerRadius(DS.rLg)
                        }
                        .disabled(isSigningIn)
                    }
                }
                .padding(.horizontal, DS.s24)
                .padding(.bottom, DS.s48)
            }
        }
    }
}

// MARK: - Page 1: Hook

struct OnboardPage1: View {
    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(alignment: .leading, spacing: DS.s24) {
                // Mark / icon
                Text("HB")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(1.5)
                    .foregroundColor(DS.bg)
                    .frame(width: 40, height: 40)
                    .background(DS.accent)
                    .cornerRadius(DS.rSm)

                VStack(alignment: .leading, spacing: DS.s12) {
                    Text("Break bad habits\nor pay the price.")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(DS.textPrimary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("No willpower required. Just consequences.")
                        .font(.system(size: 17))
                        .foregroundColor(DS.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DS.s32)

            Spacer()
        }
    }
}

// MARK: - Page 2: How it works

struct OnboardPage2: View {
    let steps: [(String, String, String)] = [
        ("1", "Choose your habits", "Driving while texting, social media, late-night screen time, and more."),
        ("2", "Set the penalty", "Decide how much you lose each time you slip. Make it painful."),
        ("3", "Pick your nemesis", "Choose an organization you dislike to receive the money automatically."),
        ("4", "We watch for you", "Screen Time API detects breaches in the background. No logging required."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: DS.s32) {
            Text("How it\nworks.")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(DS.textPrimary)
                .lineSpacing(2)
                .padding(.horizontal, DS.s32)
                .padding(.top, DS.s48)

            VStack(spacing: DS.s4) {
                ForEach(steps, id: \.0) { step in
                    HStack(alignment: .top, spacing: DS.s16) {
                        Text(step.0)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(DS.textTertiary)
                            .frame(width: 20, alignment: .trailing)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(step.1)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(DS.textPrimary)
                            Text(step.2)
                                .font(.system(size: 13))
                                .foregroundColor(DS.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, DS.s32)
                    .padding(.vertical, DS.s12)
                }
            }

            Spacer()
        }
    }
}

// MARK: - Page 3: Stakes

struct OnboardPage3: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DS.s24) {
            Spacer()

            VStack(alignment: .leading, spacing: DS.s16) {
                Text("Real\nconsequences.")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(DS.textPrimary)
                    .lineSpacing(2)

                Text("When you break a habit, your card is charged automatically and the money goes directly to the organization you despise most.")
                    .font(.system(size: 16))
                    .foregroundColor(DS.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: DS.s8) {
                FeatureRow(icon: "lock.fill",        text: "Stripe-secured payments")
                FeatureRow(icon: "eye.slash",         text: "Apple Screen Time — on-device privacy")
                FeatureRow(icon: "chart.bar",         text: "Public leaderboard")
            }

            Spacer()
        }
        .padding(.horizontal, DS.s32)
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: DS.s12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(DS.textTertiary)
                .frame(width: 18)
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(DS.textSecondary)
            Spacer()
        }
    }
}
