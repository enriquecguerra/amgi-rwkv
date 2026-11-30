//
//  ReviewDestination.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 18.08.2026.
//

import Foundation
import CasePaths
import AnkiKit
import ReviewCore

@CasePathable
enum ReviewDestination {
    case editNote(NoteRecord)
    case editTemplate(ReviewSession.TemplateTarget)
    case rwkvCardInfo(CardID)
}
