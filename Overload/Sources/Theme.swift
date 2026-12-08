import SwiftUI
import UIKit

/// Monochrome, Lift-style palette: black and white with gray surfaces,
/// red only as a tiny "today" accent and green for progress.
enum Theme {
    static func dynamic(light: CGFloat, dark: CGFloat) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(white: traits.userInterfaceStyle == .dark ? dark : light, alpha: 1)
        })
    }

    static let bg = Color(uiColor: .systemBackground)
    static let surface = dynamic(light: 0.955, dark: 0.11)
    static let field = dynamic(light: 0.905, dark: 0.18)
    static let sheet = dynamic(light: 1.0, dark: 0.075)
    static let sheetCard = dynamic(light: 0.955, dark: 0.14)
    static let ghost = dynamic(light: 0.84, dark: 0.26)
    static let ink = Color.primary
    static let muted = Color(uiColor: .secondaryLabel)
    static let faint = Color(uiColor: .tertiaryLabel)
    static let red = Color(red: 1.0, green: 0.27, blue: 0.23)
    static let green = Color(red: 0.16, green: 0.74, blue: 0.38)
}

/// The glossy black card used for "Today" and the workout summary.
struct HeroBackground: View {
    var radius: CGFloat = 26

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.25), Color(white: 0.08), Color(white: 0.015)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            LinearGradient(colors: [.clear, .white.opacity(0.11), .clear],
                           startPoint: UnitPoint(x: 0.05, y: 0), endPoint: UnitPoint(x: 0.95, y: 1))
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

/// Big black capsule button (white in dark mode).
struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(Theme.bg)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Theme.ink, in: Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

/// Number field that accepts "62,5" and "62.5" and updates live while typing.
struct WeightField: View {
    @Binding var value: Double
    var placeholder = "0"
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(.decimalPad)
            .focused($focused)
            .onAppear { text = Self.format(value) }
            .onChange(of: text) { _, new in
                let cleaned = new.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
                if cleaned.isEmpty {
                    if value != 0 { value = 0 }
                } else if let v = Double(cleaned), v != value {
                    value = v
                }
            }
            .onChange(of: value) { _, new in
                if !focused { text = Self.format(new) }
            }
            .onChange(of: focused) { _, isFocused in
                if !isFocused { text = Self.format(value) }
            }
    }

    static func format(_ v: Double) -> String {
        v == 0 ? "" : v.formatted(.number.grouping(.never).precision(.fractionLength(0...2)))
    }
}

extension View {
    func card(_ padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    func tabVisible(_ visible: Bool) -> some View {
        self.opacity(visible ? 1 : 0)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}

func fmt(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(0...2)))
}

func compact(_ value: Double) -> String {
    value >= 10_000 ? (value / 1000).formatted(.number.precision(.fractionLength(0...1))) + "k" : fmt(value.rounded())
}

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

func durationString(_ t: TimeInterval) -> String {
    let m = Int(t) / 60
    return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m) min"
}

func clock(_ t: TimeInterval) -> String {
    let s = max(0, Int(t.rounded(.up)))
    return String(format: "%d:%02d", s / 60, s % 60)
}
