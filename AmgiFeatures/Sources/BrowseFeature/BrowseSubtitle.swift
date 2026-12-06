//
//  BrowseSubtitle.swift
//  BrowseFeature
//
//  Created by Vladimir Gusev on 03.05.2026.
//

import Foundation

func compactTagSummary(_ tags: String) -> String {
    tags.split(whereSeparator: \.isWhitespace).map { tag in
        let parts = String(tag).components(separatedBy: "::")
        guard parts.count > 1, let leaf = parts.last else { return String(tag) }
        return "\(leaf) (\(parts[parts.count - 2]))"
    }
    .joined(separator: ", ")
}

func composeNoteSubtitle(notetypeName: String?, tags: String) -> String? {
    let trimmed = tags.trimmingCharacters(in: .whitespaces)
    switch (notetypeName, trimmed.isEmpty) {
    case (let name?, false): return "\(name) · \(trimmed)"
    case (let name?, true):  return name
    case (nil, false):       return trimmed
    case (nil, true):        return nil
    }
}
