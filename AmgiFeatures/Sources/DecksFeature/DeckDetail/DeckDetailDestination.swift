//
//  DeckDetailDestination.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 14.05.2026.
//

import Foundation
import CasePaths

/// Single source of truth for the deck-detail sheets and alerts. (There was a fourth, `importer`,
/// until import was consolidated into the Library toolbar on 2026-09-18.)
@CasePathable
enum DeckDetailDestination {
    case alert(DeckDetailAlert)
    case sheet(DeckDetailSheet)
}

@CasePathable
enum DeckDetailSheet: Identifiable {
    case addNote
    case showDeckOptions
    case exportFile(URL)
    case createSubdeck

    var id: String {
        switch self {
        case .addNote: "addNote"
        case .showDeckOptions: "showDeckOptions"
        case .exportFile(let url): "exportFile-\(url.absoluteString)"
        case .createSubdeck: "createSubdeck"
        }
    }
}

@CasePathable
enum DeckDetailAlert {
    case empty
    case error(title: String, message: String)
}
