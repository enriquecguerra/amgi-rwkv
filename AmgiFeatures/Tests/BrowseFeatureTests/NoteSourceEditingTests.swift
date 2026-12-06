import SwiftUI
import Testing
@testable import BrowseFeature

#if canImport(UIKit)
import UIKit

@Suite("Note source editing")
@MainActor
struct NoteSourceEditingTests {
    @Test("An untouched field keeps its original source and media")
    func unchangedEditorKeepsSource() {
        let original = "<div>First</div><div>{{c1::Second}}</div>[sound:sample.mp3]"
        var stored = original
        let field = Binding(get: { stored }, set: { stored = $0 })
        let editor = RichNoteFieldEditor.Coordinator(htmlText: field, preservesSourceHTML: true)
        let textView = UITextView()
        textView.text = original
        editor.lastPlainText = original
        editor.lastRenderedValue = original
        editor.textViewDidEndEditing(textView)
        #expect(stored == original)
    }

    @Test("An ordinary text edit keeps HTML boundaries, clozes, and sound")
    func sourceEditKeepsOtherContent() {
        let original = "<div>First</div><div>{{c1::Second}}</div>[sound:sample.mp3]"
        let edited = "<div>Revised</div><div>{{c1::Second}}</div>[sound:sample.mp3]"
        var stored = original
        let field = Binding(get: { stored }, set: { stored = $0 })
        let editor = RichNoteFieldEditor.Coordinator(htmlText: field, preservesSourceHTML: true)
        let textView = UITextView()
        editor.lastPlainText = original
        textView.text = edited
        editor.textViewDidChange(textView)
        #expect(stored == edited)
    }
}
#endif
