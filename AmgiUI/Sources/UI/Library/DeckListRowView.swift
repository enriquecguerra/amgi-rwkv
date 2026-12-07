//
//  DeckListRowView.swift
//  UI
//
//  Created by Vladimir Gusev on 14.05.2026.
//

public import SwiftUI
import Theme

public struct DeckListRowView: View {
    let data: DeckRowViewData
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    let onRename: () -> Void

    @State private var showDeleteAlert = false
    @Environment(\.palette) private var palette

    public init(
        data: DeckRowViewData,
        isSelected: Bool = false,
        onTap: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onRename: @escaping () -> Void
    ) {
        self.data = data
        self.isSelected = isSelected
        self.onTap = onTap
        self.onDelete = onDelete
        self.onRename = onRename
    }

    public var body: some View {
        let depth = DeckTileGlyph.hierarchyDepth(of: data.fullName)
        return Button(action: onTap) {
            HStack(spacing: 12) {
                DeckTile(name: data.name, depth: depth, isFiltered: data.isFiltered)
                VStack(alignment: .leading, spacing: 2) {
                    Text(data.name)
                        .amgiFont(.body)
                        .bold()
                        .foregroundStyle(palette.textPrimary)
                    Text(metaLine)
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                trailingContent
                Image(systemName: "chevron.forward")
                    .amgiFont(.micro)
                    .foregroundStyle(palette.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // A destructive swipe removes the row before the user can confirm.
            Button { showDeleteAlert = true } label: {
                Label("Delete", systemImage: "trash")
            }
            .tint(palette.danger)
            Button { onRename() } label: {
                Label("Rename", systemImage: "pencil")
            }
            .tint(.orange)
        }
        .alert("Delete \"\(data.name)\"?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the deck and all its cards.")
        }
    }

    private var metaLine: String {
        switch (data.totalCount, data.subdeckCount) {
        case (0, _):           return "Up to date"
        case (let n, 0):       return "\(n.formatted()) due"
        case (let n, let s):   return "\(n.formatted()) due · \(s) subdeck\(s == 1 ? "" : "s")"
        }
    }

    @ViewBuilder
    private var trailingContent: some View {
        if data.totalCount == 0 {
            Image(systemName: "checkmark")
                .foregroundStyle(palette.textTertiary)
        } else {
            DeckCountBadges(
                newCount: data.newCount,
                learnCount: data.learnCount,
                reviewCount: data.reviewCount
            )
        }
    }
}

// MARK: - DeckTile

struct DeckTile: View {
    let name: String
    var depth: Int? = nil
    let isFiltered: Bool
    var size: CGFloat = 40
    @Environment(\.palette) private var palette

    var body: some View {
        let resolved = DeckTileGlyph.resolve(deckName: name, depth: depth, palette: palette)
        let fill: Color
        let glyphColor: Color
        switch resolved.mode {
        case .emoji:
            fill = palette.surfaceElevated
            glyphColor = palette.textPrimary
        case .letter(let tint):
            fill = tint
            glyphColor = .white
        case .monogram(let tint):
            fill = tint.opacity(0.11)
            glyphColor = tint
        }

        let cornerRadius = size <= 32 ? AmgiRadius.small : AmgiRadius.control
        let fontSize = (size * 0.55).rounded()
        return ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(fill)
                .frame(width: size, height: size)
                .overlay(
                    Text(resolved.display)
                        .font(.system(size: fontSize, weight: .semibold))
                        .foregroundStyle(glyphColor)
                )
            if isFiltered {
                let badgeSize: CGFloat = size <= 32 ? 12 : 14
                Image(systemName: "bolt.fill")
                    .font(.system(size: size <= 32 ? 8 : 10, weight: .bold))
                    .foregroundStyle(palette.background)
                    .frame(width: badgeSize, height: badgeSize)
                    .background(palette.customStudyBadge, in: Circle())
                    .offset(x: 3, y: 3)
            }
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Due cards row") {
    DeckListRowView(
        data: DeckRowViewData(
            id: 1,
            name: "한국어",
            fullName: "한국어",
            newCount: 20,
            learnCount: 93,
            reviewCount: 74,
            isFiltered: false,
            subdeckCount: 4
        ),
        onTap: {}, onDelete: {}, onRename: {}
    )
    .padding()
    .environment(\.palette, .vividLight)
}

#Preview("Up to date row") {
    DeckListRowView(
        data: DeckRowViewData(
            id: 2,
            name: "Español",
            fullName: "Español",
            newCount: 0,
            learnCount: 0,
            reviewCount: 0,
            isFiltered: false,
            subdeckCount: 0
        ),
        onTap: {}, onDelete: {}, onRename: {}
    )
    .padding()
    .environment(\.palette, .vividLight)
}

#Preview("Filtered deck row") {
    DeckListRowView(
        data: DeckRowViewData(
            id: 3,
            name: "Hardest cards",
            fullName: "Hardest cards",
            newCount: 0,
            learnCount: 0,
            reviewCount: 24,
            isFiltered: true,
            subdeckCount: 0
        ),
        onTap: {}, onDelete: {}, onRename: {}
    )
    .padding()
    .environment(\.palette, .vividLight)
}
#endif
