import GuardCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        @Bindable var model = model
        Group {
            switch model.phase {
            case .loading: ProgressView().frame(height: 460)
            case .setup: SetupView().frame(height: 640)
            case .repair: RepairView().frame(height: model.asksForNetwork ? 600 : 460)
            case .ready(let status): HomeView(status: status)
            }
        }
        .frame(width: 460)
        .background(Color.paper)
        .background(PaperWindow())
        #if DEBUG
        .background(GeometryReader { area in
            Color.clear.onChange(of: area.frame(in: .global), initial: true) { _, frame in DebugTools.contentFrames.append(frame) }
        })
        #endif
        .toolbarBackground(.hidden, for: .windowToolbar)
        .navigationTitle("Attention Guard")
        .sheet(item: $model.panel) { panel in
            Group {
                switch panel {
                case .pick: PickView()
                case .way(let goal): WayView(goal: goal)
                case .challenge(let goal): ChallengeView(goal: goal, capture: model.capture)
                }
            }
            .environment(model)
        }
        .onChange(of: model.studio) { _, studio in
            if studio == nil { dismissWindow(id: "studio") } else { openWindow(id: "studio") }
        }
        .alert("That did not work", isPresented: Binding(
            get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK") {}
        } message: { Text(model.message ?? "") }
    }
}

struct Header: View {
    let title: String
    let detail: String
    /// Nil hides the lock.
    var isOpen: Bool?

    var body: some View {
        VStack(spacing: 6) {
            if let isOpen { Lock(isOpen: isOpen).padding(.bottom, 12) }
            Text(title).font(.title.bold())
            Text(detail).foregroundStyle(.secondary).monospacedDigit()
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
    }
}

/// The last row of a list: a button that turns into a field for a website.
struct AddressRow: View {
    @Binding var text: String
    @Binding var problem: String?
    let action: String
    /// Returns true if the website went on the list.
    let submit: () -> Bool
    @State private var isTyping = false
    @FocusState private var isFocused: Bool

    static let id = "address"

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if isTyping {
                HStack(spacing: 10) {
                    TextField("Website", text: $text, prompt: Text("example.com"))
                        .labelsHidden()
                        .textFieldStyle(.plain)
                        .autocorrectionDisabled()
                        .focused($isFocused)
                        .onSubmit { if !isEmpty { send() } }
                        .onChange(of: text) { if !isEmpty { problem = nil } }
                        .onExitCommand(perform: close)
                    Button(action, action: send).glassButton().disabled(isEmpty)
                }
                .onAppear { isFocused = true }
            } else {
                Button { isTyping = true } label: {
                    Label("Add a website", systemImage: "plus")
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if let problem { Text(problem).font(.callout).foregroundStyle(.secondary) }
        }
        .frame(minHeight: 28)
        .id(Self.id)
    }

    private var isEmpty: Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

    private func send() { if submit() { close() } }

    private func close() {
        text = ""
        problem = nil
        isTyping = false
    }
}

struct SetupView: View {
    @Environment(AppModel.self) private var model
    @State private var chosen = Set(SiteCatalog.defaultIDs)
    @State private var custom: [Site] = []
    @State private var address = ""
    @State private var problem: String?

    private var sites: [Site] { SiteCatalog.all + custom }
    /// The second step asks about the network.
    @State private var asksForNetwork = false
    @State private var isHome: Bool?

    var body: some View {
        if asksForNetwork { network } else { list }
    }

    private var network: some View {
        VStack(spacing: 0) {
            Header(title: "Where are you right now?", detail: "At home it is harder to unblock a site.")
            NetworkQuestion(isHome: $isHome).padding(24)
            Spacer(minLength: 0)
            VStack(spacing: 8) {
                Button(action: start) { Text("Start blocking").frame(maxWidth: .infinity) }
                    .mainButton()
                    .keyboardShortcut(.defaultAction)
                    .disabled(isHome == nil)
                Button("Back") { asksForNetwork = false }.glassButton().controlSize(.large)
                Text("macOS asks for your password.").font(.callout).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            Header(title: "Choose what to block", detail: "The block stays on, also after a restart.")
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(sites) { site in
                            Toggle(site.name, isOn: Binding(
                                get: { chosen.contains(site.id) },
                                set: { if $0 { chosen.insert(site.id) } else { chosen.remove(site.id) } }))
                                .frame(height: 40)
                            Divider()
                        }
                        .toggleStyle(CheckRow())
                        AddressRow(text: $address, problem: $problem, action: "Add", submit: addTyped).padding(.vertical, 6)
                        Text("""
                        To unblock a site later, you answer a question in writing or solve a coding challenge. In public \
                        you can also say on camera that you are being naughty. Then you get up to 60 minutes. \
                        Everything stays on this Mac. Video and audio are not saved.
                        """)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 12)
                    }
                    .padding(.horizontal, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
                .onChange(of: custom) { scroll.scrollTo(AddressRow.id, anchor: .bottom) }
            }
            VStack(spacing: 8) {
                Button { if address.isEmpty || addTyped() { asksForNetwork = true } } label: {
                    Text("Continue").frame(maxWidth: .infinity)
                }
                .mainButton()
                // While an address is typed, Return adds it and must not start the setup.
                .keyboardShortcut(address.isEmpty ? .defaultAction : nil)
                .disabled(chosen.isEmpty && address.isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    /// Returns false if the typed address cannot be blocked.
    @discardableResult private func addTyped() -> Bool {
        switch AddressCheck(address, listed: Array(chosen)) {
        case .problem(let text):
            problem = text
            return false
        case .site(let site):
            if !sites.contains(where: { $0.id == site.id }) { custom.append(site) }
            chosen.insert(site.id)
            address = ""
            problem = nil
            return true
        }
    }

    private func start() { model.install(sites: sites.map(\.id).filter(chosen.contains), isHome: isHome) }
}

struct RepairView: View {
    @Environment(AppModel.self) private var model
    /// Most people update at home, and home is the strict answer.
    @State private var isHome: Bool? = true

    var body: some View {
        VStack(spacing: 20) {
            Header(title: "Reconnect this app", detail: "Your sites are still blocked.", isOpen: false)
            Text("""
            A different copy of Attention Guard set up the block on this Mac. \
            This is normal after an update. Reconnect to manage the block from here. Your list stays the same.
            """)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            if model.asksForNetwork { NetworkQuestion(isHome: $isHome) }
            Button { model.install(sites: [], isHome: model.asksForNetwork ? isHome : nil) } label: { Text("Reconnect").frame(width: 160) }
                .mainButton()
                .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The first thing people see: the lock and the state. Sites that are open have a large countdown.
struct Hero: View {
    let status: GuardStatus
    @Environment(AppModel.self) private var model

    private var open: [GuardStatus.Entry] { status.entries.filter { $0.secondsLeft != nil } }
    /// The countdowns stay during a change, so only the locks move.
    private var showsTimes: Bool { !open.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            LockButton(isOpen: model.isLockOpen, size: 148).padding(.bottom, 18)
            HStack(spacing: 10) {
                if showsTimes || model.change != nil {
                    LockGlyph(isOpen: model.change == nil, unit: 0.6)
                        .frame(width: 24, height: 34)
                        .transition(.scale.combined(with: .opacity))
                }
                Text(title)
                    .font(.system(size: 28, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.opacity)
            }
            .frame(height: 34)
            if open.count > 1 {
                rows.padding(.top, 10).transition(.opacity)
            } else if let entry = open.first {
                single(entry).transition(.opacity)
            } else {
                Text(detail)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(height: 16)
                    .padding(.top, 6)
                    .transition(.opacity)
                    .help("Time you used this Mac while every site on your list was blocked. Time away from the Mac does not count.")
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity)
    }

    /// One open site: only the time. The site is not in the list below, so its button is here.
    private func single(_ entry: GuardStatus.Entry) -> some View {
        VStack(spacing: 8) {
            Text(clock(entry.secondsLeft ?? 0))
                .font(.system(size: 48, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy, value: entry.secondsLeft)
                .accessibilityLabel("\((entry.secondsLeft ?? 0) / 60) minutes left")
            Button("Block now") { model.relock(entry.site) }.glassButton().controlSize(.large)
        }
        .opacity(model.change?.site.id == entry.id ? 0.4 : 1)
        .disabled(model.change != nil)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }

    private var rows: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(open) { entry in
                    Countdown(entry: entry)
                        .opacity(model.change?.site.id == entry.id ? 0.4 : 1)
                        .transition(.opacity)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        // Three and a half fit. The half shows that there is more.
        .frame(height: min(CGFloat(open.count), 3.5) * 60 - 8)
    }

    private var title: String {
        if let change = model.change { return change.title }
        switch open.count {
        case 0: return "Your attention is guarded"
        case 1: return "\(open[0].site.name) is unblocked"
        default: return "\(open.count) sites are unblocked"
        }
    }

    private var detail: String {
        // The space stays, so nothing moves during a change.
        if model.change != nil { return " " }
        let minutes = (status.secondsSaved ?? 0) / 60
        let time = minutes < 60 ? "\(minutes) min" : "\((minutes / 60).formatted()) h \(minutes % 60) min"
        return "\(time) saved by not doomscrolling"
    }
}

/// The time that is left for one of several sites. The fill gets shorter as the time runs out.
struct Countdown: View {
    let entry: GuardStatus.Entry

    private var left: Int { entry.secondsLeft ?? 0 }
    private var share: Double { min(1, Double(left) / Double(max(1, entry.secondsTotal ?? left))) }

    var body: some View {
        HStack {
            Text(entry.site.name).font(.title2.weight(.semibold)).lineLimit(1)
            Spacer()
            Text(clock(left))
                .font(.system(size: 28, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(alignment: .leading) {
            GeometryReader { area in
                Rectangle().fill(.primary.opacity(0.13)).frame(width: area.size.width * share)
            }
        }
        .background(Color.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .animation(.linear(duration: 1), value: share)
        .animation(.snappy, value: left)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.site.name), \(left / 60) minutes left")
    }
}

struct HomeView: View {
    let status: GuardStatus
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @State private var address = ""
    @State private var problem: String?

    static let rowHeight: CGFloat = 48

    private static let margin: CGFloat = 24

    /// One open site has its time and its button at the top. The list shows open sites only if there are more.
    private var listed: [GuardStatus.Entry] {
        let open = status.entries.filter { $0.secondsLeft != nil }
        return open.count == 1 ? status.entries.filter { $0.secondsLeft == nil } : status.entries
    }

    /// The heading of the list.
    private var heading: String {
        switch status.entries.filter({ $0.secondsLeft == nil }).count {
        case 0: return "No site is blocked"
        case 1: return "1 site is blocked"
        case let blocked: return "\(blocked) sites are blocked"
        }
    }

    private var hint: String {
        if let fault = status.fault { return "The block has a problem: \(fault)" }
        let another = status.entries.contains { $0.secondsLeft != nil } ? "another" : "a"
        return "Click the lock to unblock \(another) site. Swipe left on a site to remove it."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Hero(status: status)
            Text(heading).font(.headline).padding(.horizontal, Self.margin).padding(.bottom, 8)
            // The window grows with the list. A long list scrolls, and "Add a website" stays in view.
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(listed) { entry in
                            VStack(spacing: 0) {
                                SiteRow(entry: entry, margin: Self.margin)
                                Divider().padding(.horizontal, Self.margin)
                            }
                            .id(entry.id)
                            .transition(.opacity)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: (Self.rowHeight + 1) * min(CGFloat(listed.count), 7.5))
                .onChange(of: status.entries.count) { old, new in
                    if new > old { withAnimation { scroll.scrollTo(status.entries.last?.id, anchor: .bottom) } }
                }
            }
            AddressRow(text: $address, problem: $problem, action: "Block", submit: submit)
                .padding(.horizontal, Self.margin)
                .padding(.vertical, 10)
            Text(hint)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Self.margin)
                .padding(.top, 8)
            Button("Open your journal") { openWindow(id: "journal") }
                .buttonStyle(.plain)
                .font(.callout)
                .underline()
                .padding(.horizontal, Self.margin)
                .padding(.top, 8)
                .padding(.bottom, 22)
        }
        .onAppear { model.swipe.watchTrackpad() }
        .onDisappear { model.swipe.stopWatching() }
    }

    private func submit() -> Bool {
        switch AddressCheck(address, listed: status.entries.map(\.id)) {
        case .problem(let text):
            problem = text
            return false
        case .site(let site):
            model.add(site.id)
            return true
        }
    }
}

/// One site. Swipe left with two fingers, or drag left with the mouse, to pull out Remove.
struct SiteRow: View {
    let entry: GuardStatus.Entry
    let margin: CGFloat
    @Environment(AppModel.self) private var model

    private var swipe: RowSwipe { model.swipe }
    /// How far the row is pulled, in points.
    private var pull: CGFloat { -swipe.offset(of: entry.id) }

    var body: some View {
        HStack(spacing: 10) {
            // The name stays in place, so it is clear which site Remove is for.
            Text(entry.site.name).lineLimit(1)
            Spacer()
            HStack(spacing: 10) {
                if model.change?.site.id == entry.id {
                    ProgressView().controlSize(.small)
                } else if let seconds = entry.secondsLeft {
                    Text(clock(seconds))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("\(seconds / 60) minutes left")
                    Button("Block now") { model.relock(entry.site) }.glassButton().disabled(model.change != nil)
                }
            }
            .offset(x: -pull)
        }
        .padding(.horizontal, margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { swipe.close() }
        .overlay(alignment: .trailing) {
            if pull > 0 { removeButton.padding(.trailing, margin) }
        }
        .frame(height: HomeView.rowHeight)
        .onHover { swipe.point(at: entry.id, isInside: $0) }
        .simultaneousGesture(DragGesture(minimumDistance: 6)
            .onChanged { swipe.drag(entry.id, by: $0.translation.width) }
            .onEnded { _ in swipe.settle() })
        .contextMenu { Button("Remove from the list…", action: remove) }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Remove from the list", remove)
    }

    /// A drop of red glass that follows the hand. It starts as a small circle and stretches into a button.
    private var removeButton: some View {
        let shown = min(1, pull / RowSwipe.width)
        let height = 32 * (0.4 + 0.6 * min(1, shown * 1.6))
        return Button(action: remove) {
            Text("Remove")
                .fontWeight(.medium)
                .foregroundStyle(.white)
                .fixedSize()
                .opacity(max(0, shown * 2.5 - 1.5))
                .scaleEffect(0.7 + 0.3 * shown)
                .frame(width: max(height, pull - RowSwipe.gap), height: height)
                .glassSurface(Capsule(), tint: .red.opacity(0.9))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .opacity(min(1, shown * 4))
        // The row has its own accessibility action.
        .accessibilityHidden(true)
    }

    private func remove() {
        swipe.close()
        model.panel = .way(.remove(entry.site))
    }
}

/// The question after a click on the lock.
struct PickView: View {
    @Environment(AppModel.self) private var model
    @State private var pointed: String?
    @Namespace private var glass

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Which one do you want to unblock?").font(.title2.bold())
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(model.blockedEntries) { entry in
                        row(entry)
                        if entry.id != model.blockedEntries.last?.id { Divider() }
                    }
                }
                // Room for the glass, which is wider than the lines.
                .padding(.horizontal, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: 49 * min(CGFloat(model.blockedEntries.count), 7.5))
            .padding(.horizontal, -24)
            Button("Cancel") { model.panel = nil }
                .glassButton()
                .controlSize(.large)
                .keyboardShortcut(.cancelAction)
        }
        .padding(24)
        .frame(width: 480)
        .background(Color.paper)
        #if DEBUG
        .onAppear { pointed = ProcessInfo.processInfo.environment["AG_POINTED"] }
        #endif
    }

    private func row(_ entry: GuardStatus.Entry) -> some View {
        Button { model.panel = .way(.unblock(entry.site)) } label: {
            Text(entry.site.name)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background {
            // One piece of glass that slides to the row under the pointer.
            if pointed == entry.id {
                Color.clear
                    .glassSurface(Capsule(), tint: .primary.opacity(0.08))
                    .matchedGeometryEffect(id: "pointer", in: glass)
                    .padding(.horizontal, -14)
                    .padding(.vertical, 3)
            }
        }
        .onHover { isInside in
            withAnimation(.snappy(duration: 0.22)) {
                if isInside { pointed = entry.id } else if pointed == entry.id { pointed = nil }
            }
        }
    }
}
