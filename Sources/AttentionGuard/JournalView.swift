import SwiftUI

/// Everything that the person wrote and built.
struct JournalView: View {
    @Environment(AppModel.self) private var model
    @State private var chosen: Journal.Entry.ID?

    private var journal: Journal { model.journal }
    private var entry: Journal.Entry? { journal.entries.first { $0.id == chosen } ?? journal.entries.first }

    var body: some View {
        Group {
            if journal.entries.isEmpty {
                ContentUnavailableView("Nothing here yet", systemImage: "book.closed",
                                       description: Text("The posts and the code that you make to unblock a site appear here."))
            } else {
                HStack(spacing: 0) {
                    list.frame(width: 280)
                    Divider()
                    if let entry { page(entry).id(entry.id) }
                }
            }
        }
        .frame(minWidth: 760, maxWidth: .infinity, minHeight: 480, maxHeight: .infinity)
        .background(Color.paper)
        .background(PaperWindow())
        .toolbarBackground(.hidden, for: .windowToolbar)
        .navigationTitle("Journal")
        .onAppear { journal.load() }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(journal.entries) { item in
                    Button { chosen = item.id } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title).fontWeight(.medium).lineLimit(2).multilineTextAlignment(.leading)
                            Label(item.date.formatted(date: .abbreviated, time: .omitted), systemImage: item.kind == .code ? "curlybraces" : "text.alignleft")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(entry?.id == item.id ? Color.primary.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
        }
    }

    private func page(_ entry: Journal.Entry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(entry.title).font(.system(size: 30, weight: .bold)).tracking(-0.5).fixedSize(horizontal: false, vertical: true)
                Text(entry.body)
                    .font(entry.kind == .code ? .system(size: 13, design: .monospaced) : .system(size: 17))
                    .lineSpacing(entry.kind == .code ? 4 : 6)
                    .textSelection(.enabled)
                HStack {
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(entry.body, forType: .string)
                    }
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([entry.id]) }
                }
                .glassButton()
                .controlSize(.large)
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding(32)
            .frame(maxWidth: .infinity)
        }
    }
}
