import SwiftUI

extension Color {
    /// The window background: white, or black in dark mode. Text on top uses the system's primary and secondary colors.
    static let paper = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .black : .white
    })

    /// Solid black, or white in dark mode. The primary text color is see-through, so overlapping shapes would show.
    static let ink = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .white : .black
    })

    /// The background of a countdown row.
    static let card = Color(nsColor: NSColor(name: nil) { appearance in
        NSColor(white: appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? 0.09 : 0.965, alpha: 1)
    })

    /// Signal colors for the challenge. White text is readable on "good" and "bad".
    static let good = Color(red: 0.07, green: 0.56, blue: 0.27)
    static let bad = Color(red: 0.82, green: 0.16, blue: 0.14)
}

/// Gives the window the color of its content. While the window changes its size, the content does not always
/// fill it, and the usual gray of a window would flash at the top.
struct PaperWindow: NSViewRepresentable {
    final class Finder: NSView {
        override func viewDidMoveToWindow() { window?.backgroundColor = NSColor(Color.paper) }
    }

    func makeNSView(context: Context) -> Finder { Finder() }
    func updateNSView(_ view: Finder, context: Context) {}
}

/// Liquid Glass on macOS 26 and later. Standard controls and materials on macOS 14 and 15.
extension View {
    @ViewBuilder func glassButton() -> some View {
        if #available(macOS 26, *) { buttonStyle(.glass).buttonBorderShape(.capsule) } else { buttonStyle(.bordered) }
    }

    /// The one main action on a screen: black, or white in dark mode.
    func mainButton() -> some View { modifier(MainButton()) }

    @ViewBuilder func glassSurface(_ shape: some InsettableShape, tint: Color? = nil) -> some View {
        if #available(macOS 26, *) {
            glassEffect(.regular.tint(tint), in: shape)
        } else {
            background((tint ?? .clear), in: shape).background(.regularMaterial, in: shape).overlay(shape.strokeBorder(.primary.opacity(0.1)))
        }
    }
}

private struct MainButton: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var scheme
    @Environment(\.controlActiveState) private var activity

    func body(content: Content) -> some View {
        // Fixed colors: glass changes the appearance of its label, so adaptive colors can turn black on black.
        // The system removes the tint when the button is disabled or its window is in the background.
        let label = content
            .foregroundStyle(isEnabled && activity != .inactive ? AnyShapeStyle(scheme == .dark ? Color.black : .white) : AnyShapeStyle(.secondary))
            .tint(scheme == .dark ? Color.white : .black)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
        if #available(macOS 26, *) { label.buttonStyle(.glassProminent) } else { label.buttonStyle(.borderedProminent) }
    }
}

/// The lock at the top of the window.
struct Lock: View {
    let isOpen: Bool
    var size: CGFloat = 80

    var body: some View {
        LockGlyph(isOpen: isOpen, unit: size / 80)
            .frame(width: size, height: size)
            // The glass is behind the drawing. Glass around it would make the body of the lock gray.
            .background { Color.clear.glassSurface(Circle()) }
            .accessibilityHidden(true)
    }
}

/// The drawing of a lock. The shackle lifts and tips over when it opens.
struct LockGlyph: View {
    let isOpen: Bool
    /// The closed lock is 33 units wide and 45 units high.
    let unit: CGFloat

    var body: some View {
        ZStack {
            Shackle()
                .stroke(style: StrokeStyle(lineWidth: 5.5 * unit, lineCap: .butt))
                .frame(width: 19 * unit, height: 23 * unit)
                .rotationEffect(.degrees(isOpen ? 24 : 0), anchor: .bottomTrailing)
                .offset(y: (isOpen ? -17 : -11) * unit)
            RoundedRectangle(cornerRadius: 6 * unit, style: .continuous)
                .frame(width: 33 * unit, height: 25 * unit)
                .offset(y: 9 * unit)
        }
        .foregroundStyle(Color.ink)
        .animation(.spring(response: 0.24, dampingFraction: 0.5), value: isOpen)
        .accessibilityHidden(true)
    }

    private struct Shackle: Shape {
        func path(in rect: CGRect) -> Path {
            let radius = rect.width / 2
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
            path.addArc(center: CGPoint(x: rect.midX, y: rect.minY + radius), radius: radius,
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            return path
        }
    }
}

/// The lock as a button. It grows a little under the pointer, so people see that they can click it.
struct LockButton: View {
    let isOpen: Bool
    let size: CGFloat
    @Environment(AppModel.self) private var model
    @State private var isHovered = false

    private var isBlocking: Bool { if case .block = model.change { return true } else { return false } }

    var body: some View {
        Button { model.startUnlock() } label: { Lock(isOpen: isOpen, size: size).contentShape(Circle()) }
            .buttonStyle(Press())
            .scaleEffect(isHovered && !model.isUnlocking && model.change == nil ? 1.05 : 1)
            .animation(.snappy, value: isHovered)
            // The lock gives a little when a site is blocked.
            .scaleEffect(isBlocking ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.45), value: isBlocking)
            .onHover { isHovered = $0 }
            .disabled(model.blockedEntries.isEmpty)
            .help("Unblock a site")
            .accessibilityLabel("Unblock a site")
    }

    private struct Press: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.93 : 1)
                .animation(.snappy(duration: 0.15), value: configuration.isPressed)
        }
    }
}

/// A list row with a check mark at the end. A white switch on a white knob is not readable in dark mode.
struct CheckRow: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer()
                Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(configuration.isOn ? .primary : .tertiary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
