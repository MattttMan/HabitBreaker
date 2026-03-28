#!/bin/bash
set -e

echo "🚀 HabitBreaker Setup"
echo "========================"

# Check for Homebrew
if ! command -v brew &>/dev/null; then
  echo "❌ Homebrew not found. Install at https://brew.sh"
  exit 1
fi

# Install XcodeGen if not present
if ! command -v xcodegen &>/dev/null; then
  echo "📦 Installing XcodeGen..."
  brew install xcodegen
fi

# Generate Xcode project
echo "🔨 Generating Xcode project..."
xcodegen generate

echo ""
echo "✅ Project generated: HabitBreaker.xcodeproj"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 NEXT STEPS:"
echo ""
echo "1. Open HabitBreaker.xcodeproj in Xcode"
echo ""
echo "2. Firebase Setup:"
echo "   a. Create a project at https://console.firebase.google.com"
echo "   b. Add iOS app with bundle ID: com.habitbreaker.app"
echo "   c. Download GoogleService-Info.plist"
echo "   d. Add it to Xcode under HabitBreaker target"
echo "   e. Uncomment FirebaseApp.configure() in HabitBreakerApp.swift"
echo "   f. Uncomment Firebase calls in FirestoreService.swift"
echo ""
echo "3. Stripe Setup:"
echo "   a. Create account at https://stripe.com"
echo "   b. Get publishable key from Dashboard → Developers → API Keys"
echo "   c. Replace 'pk_test_YOUR_STRIPE_KEY_HERE' in PaymentService.swift"
echo "   d. Deploy backend/server.js and update backendURL in PaymentService.swift"
echo "   e. Replace backend/.env.example with .env and fill in keys"
echo ""
echo "4. Apple Developer:"
echo "   a. Set your Team ID in project.yml (DEVELOPMENT_TEAM)"
echo "   b. Request Family Controls entitlement:"
echo "      https://developer.apple.com/contact/request/family-controls-distribution"
echo "   c. Enable App Groups: group.com.habitbreaker.app"
echo "   d. Enable Push Notifications capability"
echo ""
echo "5. Build & Run on a physical device (Screen Time API requires real hardware)"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Backend setup (optional for local testing):"
echo "  cd backend && npm install && cp .env.example .env"
echo "  # Fill in .env, then:"
echo "  npm start"
echo ""
