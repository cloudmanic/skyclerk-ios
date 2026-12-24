//
// Screen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// How wide a screen's content may grow on big windows.
enum ContentWidth: Sendable {
    /// Forms and anything read line by line.
    case form
    /// Lists and single-column pages.
    case regular
    /// Pages that lay cards out in columns.
    case wide

    var points: CGFloat { self == .form ? 560 : self == .regular ? 760 : 1120 }
}

/// The frame every screen stands in: a big title, content that scrolls and never grows past a reading width,
/// and a row of keys at the bottom that stays above the bottom bar and the keyboard.
///
/// A pushed screen gets a Back key at the bottom left and a sheet a Close key; the screen adds its own keys beside it.
struct Screen<Content: View, Bottom: View>: View {
    var title: String
    var trailing: String?
    var width: ContentWidth
    var scrolls: Bool
    var smallTitle: Bool
    /// Turns the screen's own keys off while they have nothing to do, without giving up its place in the list.
    var showsKeys: Bool
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    @Environment(\.screenContext) private var context
    @Environment(\.layoutClass) private var layout
    @Environment(\.showsBottomBar) private var showsBottomBar
    @Environment(\.leaveScreen) private var leave

    /// Creates a screen with keys at the bottom. `trailing` is the quiet word beside the title.
    /// Pass `scrolls: false` when the content manages its own scrolling or fills the screen, and
    /// `smallTitle: true` on a screen whose first content is its own headline, such as the sign.
    init(_ title: String, trailing: String? = nil, width: ContentWidth = .regular, scrolls: Bool = true, smallTitle: Bool = false,
         showsKeys: Bool = true, @ViewBuilder content: () -> Content, @ViewBuilder bottom: () -> Bottom) {
        self.title = title
        self.trailing = trailing
        self.width = width
        self.scrolls = scrolls
        self.smallTitle = smallTitle
        self.showsKeys = showsKeys
        self.content = content()
        self.bottom = bottom()
    }

    private var hasOwnKeys: Bool { Bottom.self != EmptyView.self && showsKeys }
    private var hasLeaveKey: Bool { context == .pushed || context == .sheet }
    private var isUnderAddKey: Bool { context == .root && showsBottomBar }

    var body: some View {
        Group {
            if scrolls {
                ScrollView { page.padding(.bottom, hasOwnKeys || hasLeaveKey ? 20 : isUnderAddKey ? 52 : 28) }
                    .scrollDismissesKeyboard(.interactively)
            } else {
                page
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if hasOwnKeys || hasLeaveKey { keys }
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityAction(.escape) { if hasLeaveKey { leave() } }
    }

    /// The title and the content, capped in width and centred.
    private var page: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            content
        }
        .padding(.horizontal, Metrics.gutter)
        .frame(maxWidth: width.points, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    /// The big title with its quiet trailing word.
    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .type(smallTitle ? Typography.name : Typography.title)
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("screen-title")
            Spacer(minLength: 0)
            if let trailing {
                Text(trailing).type(Typography.small).fontWeight(.semibold).foregroundStyle(Theme.mute).lineLimit(1)
            }
        }
        .padding(.horizontal, Metrics.textGutter - Metrics.gutter)
        .padding(.top, smallTitle ? 12 : context == .sheet ? 22 : 20)
        .padding(.bottom, 2)
    }

    /// The row of keys. On a first screen it keeps clear of the raised Add key.
    private var keys: some View {
        HStack(spacing: 10) {
            if hasLeaveKey { LeaveKey(isAlone: !hasOwnKeys) }
            bottom
        }
        .frame(maxWidth: 560, alignment: .leading)
        .padding(.horizontal, Metrics.gutter)
        .frame(maxWidth: width.points, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
        .padding(.bottom, isUnderAddKey ? Metrics.addKeyRise + 2 : 10)
        .background {
            // Content fades out under the keys instead of colliding with them.
            LinearGradient(stops: [.init(color: Theme.paper.opacity(0), location: 0), .init(color: Theme.paper, location: 0.22)],
                           startPoint: .top, endPoint: .bottom)
                .padding(.top, -14)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

extension Screen where Bottom == EmptyView {
    /// Creates a screen without keys of its own.
    init(_ title: String, trailing: String? = nil, width: ContentWidth = .regular, scrolls: Bool = true, smallTitle: Bool = false,
         @ViewBuilder content: () -> Content) {
        self.init(title, trailing: trailing, width: width, scrolls: scrolls, smallTitle: smallTitle, content: content) { EmptyView() }
    }
}

/// The key that leaves a screen: Back on a pushed screen, Close in a sheet.
/// With other keys beside it, it is a square with only the icon.
struct LeaveKey: View {
    var isAlone: Bool

    @Environment(\.screenContext) private var context
    @Environment(\.leaveScreen) private var leave

    var body: some View {
        let isSheet = context == .sheet
        Group {
            if isAlone {
                Button { leave() } label: { Label(isSheet ? "Close" : "Back", systemImage: isSheet ? "xmark" : "arrow.left") }
                    .buttonStyle(.key(.plain, size: .big, fills: false))
            } else {
                IconKey(isSheet ? "xmark" : "arrow.left", label: isSheet ? "Close" : "Back", size: .big) { leave() }
            }
        }
        .accessibilityIdentifier(isSheet ? "close" : "back")
    }
}

/// Lays its children out side by side when the window has room, and under each other when it has not.
/// Use it for cards that should become columns on a wide phone or an iPad.
struct Columns<Content: View>: View {
    var spacing: CGFloat
    @ViewBuilder var content: Content

    @Environment(\.layoutClass) private var layout

    /// Creates the columns.
    init(spacing: CGFloat = 14, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if layout == .compact {
            VStack(spacing: spacing) { content }
        } else {
            HStack(alignment: .top, spacing: spacing) {
                Group(subviews: content) { columns in
                    ForEach(columns) { $0.frame(maxWidth: .infinity, alignment: .top) }
                }
            }
        }
    }
}

extension View {
    /// Moves loose text in from the card edge to the text edge, so it lines up with what is inside cards.
    func textInset() -> some View { padding(.horizontal, Metrics.textGutter - Metrics.gutter) }
}
