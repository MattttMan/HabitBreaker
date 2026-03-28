import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var currentPage = 0
    @State private var isSigningIn = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    WelcomePage().tag(0)
                    HowItWorksPage().tag(1)
                    AccountabilityPage().tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentPage)

                // Page Indicators
                HStack(spacing: 8) {
                    ForEach(0..<3) { i in
                        Circle()
                            .fill(i == currentPage ? Color.red : Color.gray.opacity(0.4))
                            .frame(width: 8, height: 8)
                            .animation(.easeInOut, value: currentPage)
                    }
                }
                .padding(.bottom, 24)

                // CTA
                VStack(spacing: 12) {
                    if currentPage < 2 {
                        Button {
                            withAnimation { currentPage += 1 }
                        } label: {
                            Text("Continue")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.red)
                                .cornerRadius(16)
                        }
                    } else {
                        // Sign in buttons
                        Button {
                            Task {
                                isSigningIn = true
                                await appViewModel.signInWithApple()
                                appViewModel.completeOnboarding()
                                isSigningIn = false
                            }
                        } label: {
                            HStack {
                                Image(systemName: "apple.logo")
                                Text("Continue with Apple")
                            }
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.white)
                            .cornerRadius(16)
                        }

                        Button {
                            Task {
                                isSigningIn = true
                                await appViewModel.signInWithGoogle()
                                appViewModel.completeOnboarding()
                                isSigningIn = false
                            }
                        } label: {
                            HStack {
                                Image(systemName: "globe")
                                Text("Continue with Google")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.white.opacity(0.15))
                            .cornerRadius(16)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.3)))
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
                .overlay {
                    if isSigningIn {
                        ProgressView().tint(.white)
                    }
                }
            }
        }
    }
}

// MARK: - Onboarding Pages

struct WelcomePage: View {
    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.15))
                    .frame(width: 160, height: 160)
                Image(systemName: "bolt.shield.fill")
                    .font(.system(size: 72))
                    .foregroundColor(.red)
            }

            VStack(spacing: 16) {
                Text("HabitBreaker")
                    .font(.system(size: 36, weight: .black))
                    .foregroundColor(.white)

                Text("Your bad habits cost you money.\nAnd it goes to someone you hate.")
                    .font(.title3)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            Spacer()
        }
        .padding(.horizontal, 32)
    }
}

struct HowItWorksPage: View {
    let steps: [(icon: String, title: String, detail: String)] = [
        ("slider.horizontal.3", "Choose Your Habits", "Pick from driving & texting, social media, late-night screen time, and more."),
        ("dollarsign.circle.fill", "Set Your Stake", "Choose how much you lose per breach. Make it hurt."),
        ("building.columns.fill", "Pick Your Enemy", "Select an organization you dislike to receive the money."),
        ("eyes.inverse", "We Watch Automatically", "No manual logging. The app detects breaches in the background.")
    ]

    var body: some View {
        VStack(spacing: 24) {
            Text("How It Works")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)
                .padding(.top, 48)

            VStack(spacing: 16) {
                ForEach(steps, id: \.title) { step in
                    HStack(spacing: 16) {
                        Image(systemName: step.icon)
                            .font(.title2)
                            .foregroundColor(.red)
                            .frame(width: 44, height: 44)
                            .background(Color.red.opacity(0.15))
                            .cornerRadius(12)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.title)
                                .font(.headline)
                                .foregroundColor(.white)
                            Text(step.detail)
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(16)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 24)
    }
}

struct AccountabilityPage: View {
    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 16) {
                Text("💀")
                    .font(.system(size: 80))

                Text("Real Consequences.\nReal Change.")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                Text("When you break a habit, your card is automatically charged and the money goes directly to the organization you despise most.\n\nNo excuses. No exceptions.")
                    .font(.body)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "lock.fill")
                        .foregroundColor(.green)
                    Text("Stripe-secured payments")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                HStack {
                    Image(systemName: "eye.slash.fill")
                        .foregroundColor(.blue)
                    Text("Screen Time API — Apple-level privacy")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 32)
    }
}
