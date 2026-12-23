import AppKit
@testable import CorralCore
import Testing
@testable import CorralKit

/// Sessions sharing a card are rows under the session holding it; its shells are counted on its row.
@MainActor
struct SidebarCardTests {
    /// Window + three Claude sessions (a, b, c), a selected.
    func setup() -> (Fixture, MainWindowController, UUID, UUID, UUID) {
        let f = Fixture()
        let w = MainWindowController(manager: f.manager)
        var ids: [UUID] = []
        for _ in 0..<3 {
            f.manager.newSession(agent: .claude, cwd: f.dir.path)
            ids.append(f.selected!)
            f.manager.launchReady(ids.last!)
        }
        f.manager.select(ids[0])
        w.window?.contentView?.layoutSubtreeIfNeeded()
        return (f, w, ids[0], ids[1], ids[2])
    }

    @Test func aCardsSessionsNestUnderItsHolder() throws {
        let (f, w, a, b, _) = setup()
        defer { f.cleanup() }
        let m = f.manager!
        let sidebar = w.sidebar, outline = sidebar.outline
        let folder = m.newFolder(name: "Elsewhere")
        #expect(m.move(b, to: folder, at: nil))
        m.showBeside(b, of: a)

        let holder = sidebar.node(.session(a)), member = sidebar.node(.session(b))
        #expect(holder.children.map(\.kind) == [.session(b)])
        #expect(sidebar.node(.folder(folder)).children.isEmpty)
        #expect(outline.isItemExpanded(holder) && outline.parent(forItem: member) as? SidebarNode === holder)
        let row = outline.row(forItem: holder)
        #expect(outline.row(forItem: member) == row + 1 && outline.level(forRow: row + 1) == outline.level(forRow: row) + 1)
        #expect(sidebar.rowsMatchModel())
        // A line in the indent joins the card's rows.
        let memberView = outline.rowView(atRow: row + 1, makeIfNecessary: true) as? SidebarRowView
        let holderView = outline.rowView(atRow: row, makeIfNecessary: true) as? SidebarRowView
        #expect(memberView?.cardLineX == SidebarOutlineView.cellX(level: outline.level(forRow: row + 1)) - SidebarOutlineView.margin / 2)
        #expect(holderView?.cardLineX == nil)
        // ⌘1…9 count the rows as shown.
        let order = m.workspace.visibleSessionsInOrder
        #expect(order.firstIndex(of: b) == order.firstIndex(of: a).map { $0 + 1 })
        // The card stays open, and its sessions aren't dragged off it (Show Separately does that).
        #expect(!sidebar.outlineView(outline, shouldCollapseItem: holder))
        #expect(sidebar.outlineView(outline, pasteboardWriterForItem: member) == nil)
        #expect(sidebar.outlineView(outline, pasteboardWriterForItem: holder) != nil)

        m.showSeparately(b)
        #expect(holder.children.isEmpty)
        #expect(sidebar.node(.folder(folder)).children.map(\.kind) == [.session(b)])
        #expect(sidebar.rowsMatchModel())
    }

    @Test func dropIndexesSkipNestedRows() {
        let (f, w, a, _, c) = setup()
        defer { f.cleanup() }
        let m = f.manager!
        let sidebar = w.sidebar
        m.showBeside(c, of: a)
        let tree = m.workspace.tree
        let rows = tree.filter { $0.id != c }
        #expect(rows.count == tree.count - 1)
        for (k, item) in rows.enumerated() {
            let i = tree.firstIndex(of: item)!
            #expect(sidebar.modelIndex(tree, k) == i)
            #expect(sidebar.rowIndex(tree, i) == k)
        }
        #expect(sidebar.modelIndex(tree, rows.count) == tree.count)
        #expect(sidebar.rowIndex(tree, tree.count) == rows.count)
    }

    @Test func aHoldersRowCountsTheCardsShells() throws {
        let (f, w, a, _, _) = setup()
        defer { f.cleanup() }
        let m = f.manager!
        #expect(w.sidebar.sessionModel(a)?.subtitle.contains("shell") == false)
        m.split(a, direction: .right)
        #expect(w.sidebar.sessionModel(a)?.subtitle.hasSuffix(" · 1 shell") == true)
        m.split(a, direction: .down)
        #expect(w.sidebar.sessionModel(a)?.subtitle.hasSuffix(" · 2 shells") == true)
    }
}
