import SwiftUI

// MARK: - Design System
// Color psychology: blue = trust/control, green = success/money, red = loss/punishment (used sparingly)

enum DS {

    // MARK: Backgrounds (visible dark navy — not pure black)
    static let bg          = Color(hex: "0F172A")   // slate-900: base (clearly navy, not black)
    static let surface     = Color(hex: "1A2540")   // card surface (slightly lighter)
    static let surfaceHigh = Color(hex: "243354")   // elevated inputs/buttons
    static let border      = Color(hex: "1E3A6E")   // blue-tinted border
    static let separator   = Color(hex: "1E2A45")   // dividers

    // MARK: Semantic Colors
    static let blue        = Color(hex: "2563EB")   // blue-600: primary interactive (trust)
    static let blueMuted   = Color(hex: "1E3A8A")   // blue-900: muted blue backgrounds
    static let accent      = Color(hex: "EF4444")   // red-500: violations / money lost ONLY
    static let green       = Color(hex: "22C55E")   // green-500: streaks / success / money
    static let amber       = Color(hex: "F59E0B")   // warnings / approaching limits
    static let muted       = Color(hex: "1E293B")   // disabled / ghost button bg

    // MARK: Text
    static let textPrimary   = Color(hex: "F8FAFC")   // slate-50
    static let textSecondary = Color(hex: "64748B")   // slate-500
    static let textTertiary  = Color(hex: "334155")   // slate-700

    // MARK: Habit Type Colors (left-edge accent stripes)
    static func habitColor(_ type: HabitType) -> Color {
        switch type {
        case .drivingAndTexting: return Color(hex: "EF4444")   // red   — high danger
        case .pornography:       return Color(hex: "A855F7")   // purple
        case .socialMedia:       return Color(hex: "3B82F6")   // blue
        case .lateNightScreen:   return Color(hex: "22C55E")   // green
        case .impulseSpending:   return Color(hex: "F59E0B")   // amber
        }
    }

    // MARK: Spacing (4-pt grid)
    static let s4:  CGFloat = 4
    static let s6:  CGFloat = 6
    static let s8:  CGFloat = 8
    static let s10: CGFloat = 10
    static let s12: CGFloat = 12
    static let s14: CGFloat = 14
    static let s16: CGFloat = 16
    static let s20: CGFloat = 20
    static let s24: CGFloat = 24
    static let s32: CGFloat = 32
    static let s48: CGFloat = 48

    // MARK: Radius
    static let rSm: CGFloat = 8
    static let rMd: CGFloat = 12
    static let rLg: CGFloat = 16
    static let rXl: CGFloat = 20
}

// MARK: - Color Helper

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int & 0xFF0000) >> 16) / 255
        let g = Double((int & 0x00FF00) >> 8) / 255
        let b = Double(int & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - String Helper

extension String {
    func truncated(_ max: Int) -> String {
        count > max ? String(prefix(max)) + "…" : self
    }
}

// MARK: - Reusable Components

/// Full-width primary CTA — blue (trust)
struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isLoading {
                    ProgressView().tint(.white)
                } else {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(DS.blue)
            .cornerRadius(DS.rLg)
        }
        .disabled(isLoading)
    }
}

/// Full-width ghost button
struct GhostButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(DS.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(DS.muted.opacity(0.5))
                .cornerRadius(DS.rLg)
        }
    }
}

/// Card container
struct SurfaceCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .background(DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.rLg))
            .overlay(
                RoundedRectangle(cornerRadius: DS.rLg)
                    .stroke(DS.border, lineWidth: 1)
            )
    }
}

/// Hairline divider
struct HairlineDivider: View {
    var body: some View {
        Rectangle()
            .fill(DS.separator)
            .frame(height: 1)
    }
}

/// Section header — left-aligned label + optional right action
struct DSectionHeader: View {
    let title: String
    var action: String?
    var onAction: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.8)
                .foregroundColor(DS.textTertiary)
            Spacer()
            if let label = action, let handler = onAction {
                Button(label, action: handler)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(DS.blue)
            }
        }
    }
}

/// Monospaced stat display
struct StatLabel: View {
    let value: String
    let label: String
    var valueColor: Color = DS.textPrimary

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundColor(valueColor)
                .monospacedDigit()
            Text(label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.6)
                .foregroundColor(DS.textTertiary)
        }
    }
}
