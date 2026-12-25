//
// Cards.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

extension View {
    /// Lays the view on a square sheet with a thin edge, such as a file tile or a field. Content is clipped to it.
    func sheetBox(_ fill: Color = Theme.sheet, line: Color = Theme.rule, width: CGFloat = Metrics.Border.rule) -> some View {
        background(fill).clipShape(Rectangle()).overlay { Rectangle().strokeBorder(line, lineWidth: width) }
    }
}

/// A paper slip for a note, a hint or something that needs a second look: warm paper with a strip down its left side.
struct Slip<Content: View>: View {
    @ViewBuilder var content: Content

    /// Creates a slip.
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content
            .padding(.leading, 14)
            .padding(.trailing, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.note)
            .overlay(alignment: .leading) { Theme.noteEdge.frame(width: 3) }
    }
}

/// Rows under an optional heading. A firm rule opens the list and thin rules part the rows.
/// The current group's heading is marked with the highlighter.
struct RowGroup<Trailing: View, Content: View>: View {
    /// Whether a group is the one that matters now.
    enum Tone: Sendable {
        case current
        case past
    }

    var title: String?
    var detail: String?
    var tone: Tone
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content

    /// Creates a group with something at the end of its heading, such as a link.
    init(_ title: String? = nil, detail: String? = nil, tone: Tone = .past,
         @ViewBuilder trailing: () -> Trailing, @ViewBuilder content: () -> Content) {
        self.title = title
        self.detail = detail
        self.tone = tone
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            if let title { header(title) }
            Theme.rule2.frame(height: Metrics.Border.rule2).accessibilityHidden(true)
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    row
                    RowRule()
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// The heading with the group's name.
    private func header(_ title: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).type(Typography.cardTitle).foregroundStyle(tone == .current ? Theme.onSun : Theme.ink)
                .marked(isOn: tone == .current)
                .layoutPriority(1)
            if let detail {
                Text(detail).type(Typography.label).foregroundStyle(Theme.ink2)
            }
            Spacer(minLength: 8)
            // In a narrow column the figure stays whole, then the name, and the detail gives way first.
            trailing.layoutPriority(2)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .frame(minHeight: 40, alignment: .bottom)
        .padding(.bottom, 9)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

extension RowGroup where Trailing == EmptyView {
    /// Creates a group. Leave the title out for rows without a heading.
    init(_ title: String? = nil, detail: String? = nil, tone: Tone = .past, @ViewBuilder content: () -> Content) {
        self.init(title, detail: detail, tone: tone, trailing: { EmptyView() }, content: content)
    }
}

/// The thin rule between two rows.
struct RowRule: View {
    @Environment(\.surface) private var surface

    var body: some View {
        surface.rule.frame(height: Metrics.Border.rule).accessibilityHidden(true)
    }
}

/// Fields or facts under each other, each closed by a thin rule. Use it for a form or for the facts of a detail screen.
struct RuledStack<Content: View>: View {
    @ViewBuilder var content: Content

    /// Creates the stack.
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    row
                    RowRule()
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
