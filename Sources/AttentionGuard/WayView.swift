import GuardCore
import SwiftUI

/// "Are you at home?" and why the app asks.
struct NetworkQuestion: View {
    @Binding var isHome: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                choice(true, "I am at home", "house")
                choice(false, "I am on a public network", "cup.and.saucer")
            }
            Text("""
            In public, you can unblock a site with an embarrassing sentence. At home nobody hears it, so there you write \
            or code. The app knows this network by its router. It does not use your location, and the answer stays on this Mac.
            """)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func choice(_ value: Bool, _ title: String, _ symbol: String) -> some View {
        let isChosen = isHome == value
        return Button { isHome = value } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol).font(.title2).symbolVariant(isChosen ? .fill : .none).frame(height: 26)
                Text(title).fontWeight(.semibold).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
            .padding(14)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.ink, lineWidth: isChosen ? 2 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.snappy(duration: 0.15), value: isChosen)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// Three ways to earn an unlock: say it, write it or build it.
struct WayView: View {
    let goal: ChallengeGoal
    @Environment(AppModel.self) private var model
    @State private var isHome: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if model.place == .new {
                Text("Where are you right now?").font(.title2.bold())
                NetworkQuestion(isHome: $isHome)
                HStack {
                    cancel
                    Spacer()
                    Button("Continue") { if let isHome { model.setNetwork(isHome: isHome) } }
                        .mainButton()
                        .keyboardShortcut(.defaultAction)
                        .disabled(isHome == nil)
                }
                .padding(.top, 4)
            } else {
                Text("How do you want to earn it?").font(.title2.bold())
                VStack(spacing: 0) {
                    row("Say it", voiceDetail, "waveform", isOn: model.place.allowsVoice) { model.panel = .challenge(goal) }
                    Divider()
                    row("Write it", "Answer a question in at least \(Guard.minPostLength) characters", "text.alignleft") { model.open(.writing, for: goal) }
                    Divider()
                    row("Build it", "Lesson \(model.journal.lesson.number) of the Python course, and its challenge", "curlybraces") { model.open(.code, for: goal) }
                }
                cancel
            }
        }
        .padding(24)
        .frame(width: 480)
        .background(Color.paper)
    }

    private var cancel: some View {
        Button("Cancel") { model.panel = nil }.glassButton().controlSize(.large).keyboardShortcut(.cancelAction)
    }

    private var voiceDetail: String {
        switch model.place {
        case .away, .new: return "“\(Phrase.text(for: goal.site)),” out loud"
        case .home: return "Not at home. It is too easy when nobody hears you."
        case .offline: return "Only on a public network. This Mac is on no network that the guard can see."
        }
    }

    private func row(_ title: String, _ detail: String, _ symbol: String, isOn: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: isOn ? symbol : "lock.fill").font(.title3).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).fontWeight(.semibold)
                    Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPress())
        .disabled(!isOn)
        .opacity(isOn ? 1 : 0.45)
    }

    private struct RowPress: ButtonStyle {
        @State private var isPointed = false
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .background(Color.primary.opacity(configuration.isPressed ? 0.1 : isPointed ? 0.05 : 0), in: RoundedRectangle(cornerRadius: 14, style: .continuous).inset(by: -10))
                .onHover { isPointed = $0 }
        }
    }
}
