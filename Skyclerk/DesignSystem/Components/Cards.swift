//
// Cards.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What a view sits on, so labels and links can pick colours that read there.
enum Surface: Sendable {
    case paper
    case till
}

extension EnvironmentValues {
    /// The surface below. A `TillCard` sets `.till`.
    @Entry var surface = Surface.paper
}

extension View {
    /// Fills a rounded shape and draws the look's border on its inside edge. Content is clipped to the shape.
    func inkBox(_ fill: Color = Theme.card, radius: CGFloat = Metrics.Radius.card, line: Color = Theme.line,
                width: CGFloat = Metrics.Border.card) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return background(fill).clipShape(shape).overlay { shape.strokeBorder(line, lineWidth: width) }
    }
}

/// The white card with an ink border that holds most content.
struct PaperCard<Content: View>: View {
    var padding: CGFloat
    @ViewBuilder var content: Content

    /// Creates a card. Pass `padding: 0` when the content draws to the edges.
    init(padding: CGFloat = Metrics.Space.l, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .inkBox()
    }
}

/// The one dark card, for the big numbers and the chart. Its content is drawn as in dark mode,
/// so text is pale, section labels are sky and links are sun.
struct TillCard<Content: View>: View {
    var padding: CGFloat
    @ViewBuilder var content: Content

    /// Creates the dark card.
    init(padding: CGFloat = Metrics.Space.l, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .environment(\.colorScheme, .dark)
            .environment(\.surface, .till)
            .inkBox(Theme.till, line: Theme.tillEdge)
    }
}

/// A warm card for a note, a hint or something that needs a second look.
struct NoteCard<Content: View>: View {
    @ViewBuilder var content: Content

    /// Creates a note card.
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content
            .padding(Metrics.Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .inkBox(Theme.note, radius: Metrics.Radius.group)
    }
}

/// A card of rows under an optional header strip. Rules are drawn between the rows.
/// The current group's strip is sun yellow, earlier ones grey.
struct GroupCard<Trailing: View, Content: View>: View {
    /// Which strip a group gets.
    enum Tone: Sendable {
        case current
        case past
    }

    var title: String?
    var detail: String?
    var tone: Tone
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content

    /// Creates a group with something at the end of its strip, such as a `Tag`.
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
            Group(subviews: content) { rows in
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { RowRule() }
                    row
                }
            }
        }
        .frame(maxWidth: .infinity)
        .inkBox(radius: Metrics.Radius.group)
    }

    /// The strip with the group's name.
    private func header(_ title: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title).type(Typography.groupTitle)
            if let detail {
                Text(detail).type(Typography.groupTitle.sized(14)).fontWeight(.semibold).opacity(0.85)
            }
            Spacer(minLength: 8)
            trailing
        }
        .lineLimit(1)
        .foregroundStyle(tone == .current ? Theme.onSun : Theme.ink)
        .padding(.leading, 14)
        .padding(.trailing, 12)
        .frame(minHeight: 38)
        .background(tone == .current ? Theme.sun : Theme.strip)
        .overlay(alignment: .bottom) { Theme.line.frame(height: Metrics.Border.card) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

extension GroupCard where Trailing == EmptyView {
    /// Creates a group. Leave the title out for rows without a strip.
    init(_ title: String? = nil, detail: String? = nil, tone: Tone = .past, @ViewBuilder content: () -> Content) {
        self.init(title, detail: detail, tone: tone, trailing: { EmptyView() }, content: content)
    }
}

/// The thin rule between two rows.
struct RowRule: View {
    var body: some View {
        Theme.hairline.frame(height: Metrics.Border.hairline).accessibilityHidden(true)
    }
}
