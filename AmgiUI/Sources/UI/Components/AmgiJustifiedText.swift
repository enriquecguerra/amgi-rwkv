//
//  AmgiJustifiedText.swift
//  UI
//

public import SwiftUI
public import Theme
#if canImport(UIKit) && !os(watchOS)
internal import Foundation
internal import UIKit
#endif

/// Multi-line prose view rendered with full justification and automatic
/// hyphenation on iOS, tracking `AmgiFont`, `AppFont`, and Dynamic Type.
public struct AmgiJustifiedText: View {
    private let text: String
    private let style: AmgiFont
    private let color: Color?

    @Environment(\.palette) private var palette
    @Environment(\.appFont) private var appFont
    @ScaledMetric private var scaledSize: CGFloat

    public init(_ text: String, style: AmgiFont = .caption, color: Color? = nil) {
        self.text = text
        self.style = style
        self.color = color
        _scaledSize = ScaledMetric(wrappedValue: style.size, relativeTo: style.textStyle)
    }

    public var body: some View {
        let resolvedColor = color ?? palette.textSecondary
        #if canImport(UIKit) && !os(watchOS)
        JustifiedLabelRepresentable(
            text: text,
            uiFont: resolvedUIFont,
            tracking: scaledTracking,
            uiColor: UIColor(resolvedColor)
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel(text)
        #else
        Text(text)
            .amgiFont(style)
            .foregroundStyle(resolvedColor)
            .frame(maxWidth: .infinity, alignment: .leading)
        #endif
    }

    private var scaledTracking: CGFloat {
        style.size > 0 ? style.tracking * (scaledSize / style.size) : style.tracking
    }

    #if canImport(UIKit) && !os(watchOS)
    private var resolvedUIFont: UIFont {
        let uiWeight: UIFont.Weight = switch style.weight {
        case .bold: .bold
        case .semibold: .semibold
        case .medium: .medium
        default: .regular
        }
        let base = UIFont.systemFont(ofSize: scaledSize, weight: uiWeight)
        let design: UIFontDescriptor.SystemDesign = (appFont == .serif || style == .serifTitle) ? .serif : .default
        if let descriptor = base.fontDescriptor.withDesign(design) {
            return UIFont(descriptor: descriptor, size: scaledSize)
        }
        return base
    }
    #endif
}

/// Bulleted prose row with hanging indentation (subsequent wrapped lines align
/// beneath the start of the text rather than beneath the bullet glyph) and
/// justified + hyphenated body text.
public struct AmgiBulletRow: View {
    private let text: String
    private let style: AmgiFont
    private let color: Color?

    @Environment(\.palette) private var palette

    public init(_ text: String, style: AmgiFont = .caption, color: Color? = nil) {
        self.text = text
        self.style = style
        self.color = color
    }

    public var body: some View {
        let resolvedColor = color ?? palette.textSecondary
        HStack(alignment: .firstTextBaseline, spacing: AmgiSpacing.xs + AmgiSpacing.xxs) {
            Text("•")
                .amgiFont(style)
                .foregroundStyle(resolvedColor)
                .accessibilityHidden(true)
            AmgiJustifiedText(text, style: style, color: resolvedColor)
        }
    }
}

#if canImport(UIKit) && !os(watchOS)
private struct JustifiedLabelRepresentable: UIViewRepresentable {
    let text: String
    let uiFont: UIFont
    let tracking: CGFloat
    let uiColor: UIColor

    func makeUIView(context: Context) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.backgroundColor = .clear
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.required, for: .vertical)
        return label
    }

    func updateUIView(_ label: UILabel, context: Context) {
        label.attributedText = makeAttributedString()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
        let targetWidth = proposal.width ?? uiView.bounds.width
        guard targetWidth > 0, targetWidth.isFinite else { return nil }
        uiView.preferredMaxLayoutWidth = targetWidth
        let fitting = uiView.sizeThatFits(CGSize(width: targetWidth, height: .greatestFiniteMagnitude))
        return CGSize(width: targetWidth, height: fitting.height.rounded(.up))
    }

    private func makeAttributedString() -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .justified
        paragraph.hyphenationFactor = 1.0
        paragraph.lineBreakMode = .byWordWrapping
        return NSAttributedString(
            string: text,
            attributes: [
                .font: uiFont,
                .foregroundColor: uiColor,
                .kern: tracking,
                .paragraphStyle: paragraph,
            ]
        )
    }
}
#endif
