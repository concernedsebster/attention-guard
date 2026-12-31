import AppKit
import SwiftUI

/// A text view that takes text only from the keyboard. Text that was copied inside the same editor can be pasted again.
class OwnWordsTextView: NSTextView {
    var onRefusal: (() -> Void)?
    private var ownCopy: (text: String, change: Int)?

    private func remember() {
        ownCopy = NSPasteboard.general.string(forType: .string).map { ($0, NSPasteboard.general.changeCount) }
    }

    override func copy(_ sender: Any?) { super.copy(sender); remember() }
    override func cut(_ sender: Any?) { super.cut(sender); remember() }

    override func paste(_ sender: Any?) {
        guard let ownCopy, ownCopy.change == NSPasteboard.general.changeCount else {
            NSSound.beep()
            onRefusal?()
            return
        }
        insertText(ownCopy.text, replacementRange: selectedRange())
    }

    override func pasteAsPlainText(_ sender: Any?) { paste(sender) }
    override func pasteAsRichText(_ sender: Any?) { paste(sender) }
    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool { false }
    // Services and drops come through here.
    override func readSelection(from pasteboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool { false }

    fileprivate func setUp() {
        isRichText = false
        allowsUndo = true
        drawsBackground = false
        insertionPointColor = .labelColor
        isVerticallyResizable = true
        autoresizingMask = [.width]
        maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        inlinePredictionType = .no
        isAutomaticTextCompletionEnabled = false
        // Writing Tools would write the post.
        if #available(macOS 15, *) { writingToolsBehavior = .none }
    }
}

private func scroller(for view: NSTextView) -> NSScrollView {
    let scroll = NSScrollView()
    scroll.drawsBackground = false
    scroll.hasVerticalScroller = true
    scroll.scrollerStyle = .overlay
    scroll.documentView = view
    return scroll
}

/// The page for the post: large type, a calm line length, and nothing else.
struct ProseEditor: NSViewRepresentable {
    @Binding var text: String
    let isEditable: Bool
    let onRefusal: () -> Void

    static let font = NSFont.systemFont(ofSize: 19)

    final class Page: OwnWordsTextView {
        static let measure: CGFloat = 640

        /// Keeps the lines at a length that is easy to read, in the middle of the window.
        override func setFrameSize(_ size: NSSize) {
            super.setFrameSize(size)
            let side = max(32, (size.width - Self.measure) / 2)
            if abs(textContainerInset.width - side) > 0.5 { textContainerInset = NSSize(width: side, height: 8) }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ProseEditor
        init(_ parent: ProseEditor) { self.parent = parent }
        func textDidChange(_ notification: Notification) { parent.text = (notification.object as? NSTextView)?.string ?? "" }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let page = Page(frame: .zero)
        page.setUp()
        page.delegate = context.coordinator
        page.onRefusal = onRefusal
        page.isContinuousSpellCheckingEnabled = true
        page.setAccessibilityLabel("Your answer")
        let lines = NSMutableParagraphStyle()
        lines.lineSpacing = 7
        lines.paragraphSpacing = 4
        page.defaultParagraphStyle = lines
        page.font = Self.font
        page.typingAttributes = [.font: Self.font, .paragraphStyle: lines, .foregroundColor: NSColor.labelColor]
        page.textContainer?.lineFragmentPadding = 0
        page.string = text
        page.setSelectedRange(NSRange(location: (text as NSString).length, length: 0))
        let scroll = scroller(for: page)
        DispatchQueue.main.async { page.window?.makeFirstResponder(page) }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let page = scroll.documentView as? Page else { return }
        page.isEditable = isEditable
        if page.string != text { page.string = text }
    }
}

// MARK: Code

/// Colors Python with weight and shades of gray only.
enum Highlighter {
    private static func make(_ pattern: String) -> NSRegularExpression { try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) }
    private static let words = make(#"\b(def|return|if|elif|else|for|while|in|not|and|or|is|class|import|from|as|try|except|finally|raise|with|async|await|pass|break|continue|lambda|global|nonlocal|yield|assert|del)\b|^\s*@\w[\w.]*"#)
    private static let values = make(#"\b(\d[\d_]*(\.\d+)?|True|False|None|self)\b"#)
    /// Comments and texts are one rule, so "#" in a text is not a comment.
    private static let quiet = make(#"(#[^\n]*)|(((?<!\w)[rbfRBF]{1,2})?(\"""(.*?)(\"""|\z)|\'\'\'(.*?)(\'\'\'|\z)|"(\\.|[^"\\\n])*"?|'(\\.|[^'\\\n])*'?))"#)

    static let font = NSFont.monospacedSystemFont(ofSize: 13.5, weight: .regular)
    private static let bold = NSFont.monospacedSystemFont(ofSize: 13.5, weight: .bold)
    private static let slanted = NSFontManager.shared.convert(font, toHaveTrait: .italicFontMask)

    static func color(_ storage: NSMutableAttributedString) {
        let all = NSRange(location: 0, length: storage.length)
        storage.beginEditing()
        storage.setAttributes([.font: font, .foregroundColor: NSColor.labelColor, .paragraphStyle: lines], range: all)
        for match in words.matches(in: storage.string, range: all) { storage.addAttribute(.font, value: bold, range: match.range) }
        for match in values.matches(in: storage.string, range: all) { storage.addAttribute(.foregroundColor, value: NSColor.secondaryLabelColor, range: match.range) }
        for match in quiet.matches(in: storage.string, range: all) {
            let isComment = match.range(at: 1).location != NSNotFound
            storage.addAttributes([.font: isComment ? slanted : font,
                                   .foregroundColor: isComment ? NSColor.tertiaryLabelColor : .secondaryLabelColor], range: match.range)
        }
        storage.endEditing()
    }

    /// For the examples in a lesson.
    static func colored(_ code: String) -> AttributedString {
        let text = NSMutableAttributedString(string: code)
        color(text)
        return (try? AttributedString(text, including: \.appKit)) ?? AttributedString(code)
    }

    static let lines: NSParagraphStyle = {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 5
        return style
    }()
}

/// A small code editor: line numbers, a mark on the current line, pairs, and indents that follow the code.
struct CodeEditor: NSViewRepresentable {
    @Binding var text: String
    let isEditable: Bool
    let onRefusal: () -> Void

    final class Editor: OwnWordsTextView {
        private static let indent = "    "
        private static let pairs: [String: String] = ["(": ")", "[": "]", "{": "}", "\"": "\"", "'": "'", "`": "`"]

        private var code: NSString { string as NSString }
        private func character(at index: Int) -> String { index >= 0 && index < code.length ? code.substring(with: NSRange(location: index, length: 1)) : "" }

        override func insertText(_ value: Any, replacementRange: NSRange) {
            let place = selectedRange()
            guard let typed = value as? String, typed.count == 1, replacementRange.location == NSNotFound else {
                return super.insertText(value, replacementRange: replacementRange)
            }
            let next = character(at: place.location)
            // Typing over the end that the editor added.
            if place.length == 0, typed == next, Self.pairs.values.contains(typed) { return setSelectedRange(NSRange(location: place.location + 1, length: 0)) }
            guard let end = Self.pairs[typed] else { return super.insertText(value, replacementRange: replacementRange) }
            if place.length > 0 {
                super.insertText(typed + code.substring(with: place) + end, replacementRange: place)
                return setSelectedRange(NSRange(location: place.location + 1, length: place.length))
            }
            // An apostrophe in a word is not the start of a text.
            let isQuote = typed == end, before = character(at: place.location - 1)
            let isFree = next.isEmpty || " \n\t)]};,<".contains(next)
            let start = code.lineRange(for: NSRange(location: place.location, length: 0)).location
            let line = code.substring(with: NSRange(location: start, length: place.location - start))
            // f"..." is a text too. A second quote in the line ends the text and starts no new one.
            let isInWord = (before.first.map { $0.isLetter || $0.isNumber } ?? false) && line.range(of: #"(^|\W)[rbfRBF]{1,2}$"#, options: .regularExpression) == nil
            let isEnd = line.filter { String($0) == typed }.count % 2 == 1
            guard isFree, !(isQuote && (isInWord || isEnd)) else {
                return super.insertText(value, replacementRange: replacementRange)
            }
            super.insertText(typed + end, replacementRange: replacementRange)
            setSelectedRange(NSRange(location: place.location + 1, length: 0))
        }

        override func deleteBackward(_ sender: Any?) {
            let place = selectedRange()
            if place.length == 0, let end = Self.pairs[character(at: place.location - 1)], end == character(at: place.location) {
                return super.insertText("", replacementRange: NSRange(location: place.location - 1, length: 2))
            }
            // One key takes a whole step of the indent away.
            let start = code.lineRange(for: NSRange(location: place.location, length: 0)).location
            let before = code.substring(with: NSRange(location: start, length: place.location - start))
            if place.length == 0, !before.isEmpty, before.count % 4 == 0, before.allSatisfy({ $0 == " " }) {
                return super.insertText("", replacementRange: NSRange(location: place.location - 4, length: 4))
            }
            super.deleteBackward(sender)
        }

        override func insertNewline(_ sender: Any?) {
            let place = selectedRange()
            let start = code.lineRange(for: NSRange(location: place.location, length: 0)).location
            let line = code.substring(with: NSRange(location: start, length: place.location - start))
            let indent = String(line.prefix { $0 == " " })
            let before = character(at: place.location - 1), after = character(at: NSMaxRange(place))
            let word = line.trimmingCharacters(in: .whitespaces)
            // After these words, nothing more can follow in the same block.
            let ends = ["return", "raise", "pass", "break", "continue"].contains { word == $0 || word.hasPrefix($0 + " ") }
            let opens = ["{", "(", "["].contains(before)
            if before == ":" { return super.insertText("\n" + indent + Self.indent, replacementRange: place) }
            guard opens else { return super.insertText("\n" + (ends ? String(indent.dropLast(4)) : indent), replacementRange: place) }
            let closes = Self.pairs[before] == after
            super.insertText("\n" + indent + Self.indent + (closes ? "\n" + indent : ""), replacementRange: place)
            setSelectedRange(NSRange(location: place.location + indent.count + 5, length: 0))
        }

        override func insertTab(_ sender: Any?) {
            if selectedRange().length > 0 { changeLines { $0.isEmpty ? $0 : Self.indent + $0 } } else { super.insertText(Self.indent, replacementRange: selectedRange()) }
        }

        override func insertBacktab(_ sender: Any?) { changeLines { String($0.dropFirst(min(4, $0.prefix { $0 == " " }.count))) } }

        override func performKeyEquivalent(with event: NSEvent) -> Bool {
            guard window?.firstResponder === self, isEditable, event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
                  event.charactersIgnoringModifiers == "/" else { return super.performKeyEquivalent(with: event) }
            toggleComment()
            return true
        }

        private func toggleComment() {
            changeLines { (line: String) -> String in
                let indent = String(line.prefix { $0 == " " }), rest = String(line.dropFirst(indent.count))
                if rest.isEmpty { return line }
                return indent + (rest.hasPrefix("# ") ? String(rest.dropFirst(2)) : "# " + rest)
            }
        }

        private func changeLines(_ change: (String) -> String) {
            let range = code.lineRange(for: selectedRange())
            var lines = code.substring(with: range).components(separatedBy: "\n")
            let hasEnd = lines.count > 1 && lines.last == ""
            if hasEnd { lines.removeLast() }
            let new = lines.map(change).joined(separator: "\n") + (hasEnd ? "\n" : "")
            super.insertText(new, replacementRange: range)
            let length = (new as NSString).length - (hasEnd ? 1 : 0)
            setSelectedRange(lines.count > 1 ? NSRange(location: range.location, length: length) : NSRange(location: range.location + length, length: 0))
        }

        /// The range of the line with the cursor, on the screen.
        fileprivate var currentLine: NSRect? {
            guard let layoutManager, selectedRange().length == 0 else { return nil }
            let place = selectedRange().location
            var line: NSRect
            if place >= code.length, layoutManager.extraLineFragmentTextContainer != nil {
                line = layoutManager.extraLineFragmentRect
            } else if code.length > 0 {
                line = layoutManager.lineFragmentRect(forGlyphAt: layoutManager.glyphIndexForCharacter(at: min(place, code.length - 1)), effectiveRange: nil)
            } else { return nil }
            line.origin.x = 0
            line.origin.y += textContainerOrigin.y
            line.size.width = bounds.width
            return line
        }

        override func drawBackground(in rect: NSRect) {
            super.drawBackground(in: rect)
            guard isEditable, window?.firstResponder === self, let line = currentLine else { return }
            NSColor.labelColor.withAlphaComponent(0.05).setFill()
            line.fill()
        }

        override func setSelectedRanges(_ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool) {
            super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting)
            needsDisplay = true
            enclosingScrollView?.verticalRulerView?.needsDisplay = true
        }
    }

    final class Numbers: NSRulerView {
        init(_ editor: Editor, scroll: NSScrollView) {
            super.init(scrollView: scroll, orientation: .verticalRuler)
            clientView = editor
            ruleThickness = 44
            clipsToBounds = true
        }

        @available(*, unavailable) required init(coder: NSCoder) { fatalError() }

        override func draw(_ rect: NSRect) { drawHashMarksAndLabels(in: rect) }

        override func drawHashMarksAndLabels(in rect: NSRect) {
            guard let editor = clientView as? Editor, let layout = editor.layoutManager, let container = editor.textContainer else { return }
            let text = editor.string as NSString
            let shift = convert(NSPoint.zero, from: editor).y + editor.textContainerOrigin.y
            let visible = layout.characterRange(forGlyphRange: layout.glyphRange(forBoundingRect: editor.visibleRect, in: container), actualGlyphRange: nil)
            let cursor = editor.selectedRange().location
            var number = 1, start = 0
            func draw(_ line: NSRect, isCurrent: Bool) {
                let label = NSAttributedString(string: String(number), attributes: [
                    .font: NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular),
                    .foregroundColor: isCurrent ? NSColor.labelColor : .tertiaryLabelColor])
                label.draw(at: NSPoint(x: ruleThickness - 12 - label.size().width, y: line.minY + shift + 2))
            }
            while start < text.length {
                let range = text.lineRange(for: NSRange(location: start, length: 0))
                if NSMaxRange(range) >= visible.location, start <= NSMaxRange(visible) {
                    let line = layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: start), effectiveRange: nil)
                    draw(line, isCurrent: NSLocationInRange(cursor, range))
                }
                start = NSMaxRange(range)
                number += 1
            }
            if layout.extraLineFragmentTextContainer != nil { draw(layout.extraLineFragmentRect, isCurrent: cursor >= text.length) }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CodeEditor
        init(_ parent: CodeEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let editor = notification.object as? Editor else { return }
            if let storage = editor.textStorage, !editor.hasMarkedText() { Highlighter.color(storage) }
            parent.text = editor.string
            editor.enclosingScrollView?.verticalRulerView?.needsDisplay = true
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        // The older layout system, because line numbers need its line positions.
        let storage = NSTextStorage(), layout = NSLayoutManager()
        let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)
        let editor = Editor(frame: .zero, textContainer: container)
        editor.setUp()
        editor.delegate = context.coordinator
        editor.onRefusal = onRefusal
        editor.font = Highlighter.font
        editor.defaultParagraphStyle = Highlighter.lines
        editor.typingAttributes = [.font: Highlighter.font, .paragraphStyle: Highlighter.lines, .foregroundColor: NSColor.labelColor]
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isAutomaticTextReplacementEnabled = false
        editor.isAutomaticSpellingCorrectionEnabled = false
        editor.isContinuousSpellCheckingEnabled = false
        editor.isEditable = isEditable
        editor.textContainerInset = NSSize(width: 4, height: 14)
        editor.setAccessibilityLabel("main.py")
        editor.string = text
        Highlighter.color(storage)
        let scroll = scroller(for: editor)
        scroll.verticalRulerView = Numbers(editor, scroll: scroll)
        scroll.hasVerticalRuler = true
        scroll.rulersVisible = true
        // The numbers must follow the text.
        scroll.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(forName: NSView.boundsDidChangeNotification, object: scroll.contentView, queue: .main) { [weak scroll] _ in
            MainActor.assumeIsolated { scroll?.verticalRulerView?.needsDisplay = true }
        }
        DispatchQueue.main.async { if isEditable { editor.window?.makeFirstResponder(editor) } }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let editor = scroll.documentView as? Editor, editor.string != text else { return }
        editor.string = text
        if let storage = editor.textStorage { Highlighter.color(storage) }
    }
}
