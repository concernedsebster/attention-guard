import AppKit
import Observation
import SwiftUI

/// Pulls the Remove button out of one list row.
/// SwiftUI has swipe actions for a List only, and those do not react to a mouse drag.
@MainActor @Observable
final class RowSwipe {
    /// How far a row opens: the Remove button and a gap.
    static let width: CGFloat = 102
    static let gap: CGFloat = 10

    private var row: String?
    private var distance: CGFloat = 0
    @ObservationIgnored private var start: CGFloat?
    @ObservationIgnored private var pointed: String?
    @ObservationIgnored private var monitor: Any?

    private enum Scroll { case none, undecided, sideways, other }
    @ObservationIgnored private var scroll = Scroll.none
    @ObservationIgnored private var travel = CGSize.zero

    /// Zero or less.
    func offset(of id: String) -> CGFloat { id == row ? distance : 0 }

    func point(at id: String, isInside: Bool) {
        if isInside { pointed = id } else if pointed == id { pointed = nil }
    }

    /// `translation` counts from the start of the movement.
    func drag(_ id: String, by translation: CGFloat) {
        if start == nil || row != id {
            start = offset(of: id)
            row = id
        }
        let wanted = min(0, (start ?? 0) + translation)
        // Past the button, the row moves slower than the hand.
        distance = wanted < -Self.width ? -Self.width + (wanted + Self.width) * 0.25 : wanted
    }

    /// The movement ended: stay open or go back.
    func settle() {
        start = nil
        withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) { distance = distance < -Self.width / 2 ? -Self.width : 0 }
    }

    func close() {
        start = nil
        withAnimation(.snappy(duration: 0.25)) { distance = 0 }
    }

    func watchTrackpad() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            MainActor.assumeIsolated { self?.takes(event) ?? false } ? nil : event
        }
    }

    func stopWatching() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    /// Returns true for a sideways movement over a row. Other scrolling goes to the list.
    func takes(_ event: NSEvent) -> Bool {
        // What the trackpad sends after the fingers lift belongs to the same movement.
        if !event.momentumPhase.isEmpty { return scroll == .sideways }
        if event.phase.contains(.began) {
            scroll = pointed == nil ? .other : .undecided
            travel = .zero
        }
        guard scroll == .undecided || scroll == .sideways, let pointed = start == nil ? pointed : row else { return false }
        if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
            guard scroll == .sideways else { return false }
            settle()
            return true
        }
        // Follow the fingers, also when "natural scrolling" is off.
        travel.width += event.isDirectionInvertedFromDevice ? event.scrollingDeltaX : -event.scrollingDeltaX
        travel.height += event.scrollingDeltaY
        if scroll == .undecided {
            guard abs(travel.width) + abs(travel.height) >= 4 else { return false }
            scroll = abs(travel.width) > abs(travel.height) ? .sideways : .other
        }
        guard scroll == .sideways else { return false }
        drag(pointed, by: travel.width)
        return true
    }
}
