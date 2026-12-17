import SwiftUI
import UIKit

/// Colors and fonts. Every color in the app comes from here.
/// Purple carries structure (task blocks, primary actions);
/// orange carries energy (the "now" line, the active task, Plan my Day!).
enum Theme {
    static let bg = Color(light: 0xFBF9FF, dark: 0x120C1C)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1B1428)
    static let surface2 = Color(light: 0xF4F0FC, dark: 0x231A34)
    static let ink = Color(light: 0x1F1533, dark: 0xF4EFFF)
    static let muted = Color(light: 0x6D6385, dark: 0xA99DC4)
    static let line = Color(light: 0xECE6F7, dark: 0x2A2140)
    static let lineStrong = Color(light: 0xD9CFEE, dark: 0x3A2E56)
    /// Behind the scrolling timeline track, so it stands apart from the card.
    static let track = Color(light: 0xEFE8FB, dark: 0x0E0916)

    static let purple = Color(light: 0x6B2EE6, dark: 0x7C4DFF)
    static let purpleStrong = Color(light: 0x5420C2, dark: 0x6633F0)
    static let purpleSoft = Color(light: 0xEEE6FF, dark: 0x2B1F4A)
    static let onPurple = Color.white

    static let orange = Color(light: 0xFF6A1F, dark: 0xFF8440)
    static let orangeStrong = Color(light: 0xE8550B, dark: 0xFF9A5C)
    static let orangeSoft = Color(light: 0xFFEADD, dark: 0x3B2216)
    static let onOrange = Color(light: 0x24103A, dark: 0x1D0B02)

    static let danger = Color(light: 0xD92F45, dark: 0xFF5A6E)
    static let past = Color(light: 0x6B2EE6, dark: 0x8A5CF6).opacity(0.06)

    /// Calendar events are a quiet step away from the track, so they never read as tasks:
    /// slightly darker in light mode, slightly lighter in dark (the track is nearly black).
    static let event = Color(light: 0xDDD1F3, dark: 0x1F1731)
    static let eventLine = Color(light: 0xC3B2E4, dark: 0x3F325E)
    static let onEvent = Color(light: 0x51456B, dark: 0xB3A6CE)

    /// Big, rounded, heavy: the app's display voice.
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }

    /// Times and numbers, so digits line up.
    static func mono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    /// A color that switches with light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.onPurple)
            .padding(.horizontal, 18)
            .frame(minHeight: 52)
            .background(configuration.isPressed ? Theme.purpleStrong : Theme.purple,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct CTAButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.display(17))
            .foregroundStyle(Theme.onOrange)
            .padding(.horizontal, 18)
            .frame(minHeight: 44)
            .background(configuration.isPressed ? Theme.orangeStrong : Theme.orange,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(configuration.isPressed ? Theme.ink : Theme.muted)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Theme.lineStrong, lineWidth: 1.5))
            .contentShape(Rectangle())
    }
}

/// A small on/off pill, quieter than the buttons beside it: filled when on, outlined when off.
struct ChipToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            configuration.label
                .labelStyle(.titleAndIcon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(configuration.isOn ? Theme.purple : Theme.muted)
                .padding(.horizontal, 10)
                .frame(minHeight: 30)
                .background(configuration.isOn ? Theme.purpleSoft : .clear, in: Capsule())
                .overlay(Capsule().strokeBorder(configuration.isOn ? .clear : Theme.lineStrong, lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

// MARK: - Card

extension View {
    /// The white panel used for the plan and the timeline.
    func card(padding: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.line))
    }
}
