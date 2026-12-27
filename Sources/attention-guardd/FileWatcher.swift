import Foundation

/// Calls back soon after a file changes, also when another file takes its place or it is deleted.
/// It costs nothing while nothing happens.
final class FileWatcher {
    private let path: String
    private let queue: DispatchQueue
    private let changed: () -> Void
    private var folder: DispatchSourceFileSystemObject?
    private var file: DispatchSourceFileSystemObject?
    private var isWaiting = false

    init(path: String, queue: DispatchQueue, changed: @escaping () -> Void) {
        self.path = path
        self.queue = queue
        self.changed = changed
        folder = source((path as NSString).deletingLastPathComponent, [.write])
        file = source(path, [.write, .extend, .delete, .rename])
    }

    private func source(_ path: String, _ events: DispatchSource.FileSystemEvent) -> DispatchSourceFileSystemObject? {
        let descriptor = open(path, O_EVTONLY)
        guard descriptor >= 0 else { return nil }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: events, queue: queue)
        source.setEventHandler { [weak self] in self?.note() }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        return source
    }

    /// Many changes in a short time count as one, so a program that writes all the time cannot keep the daemon busy.
    private func note() {
        guard !isWaiting else { return }
        isWaiting = true
        queue.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self else { return }
            self.isWaiting = false
            // The path can now lead to a new file. Watch it first, so no later change is lost.
            self.file?.cancel()
            self.file = self.source(self.path, [.write, .extend, .delete, .rename])
            self.changed()
        }
    }
}
