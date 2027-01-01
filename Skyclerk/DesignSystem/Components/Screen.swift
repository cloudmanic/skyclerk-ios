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
    /// Pages that lay sections out in columns.
    case wide

    var points: CGFloat { self == .form ? 560 : self == .regular ? 760 : 1120 }
}

/// Where a screen's hero stands.
enum HeroPlacement: Sendable {
    /// Across the top, scrolling away with the page.
    case top
    /// Down the left side on medium and wide windows, staying put while the page scrolls. On a phone it is on top.
    case side
}

/// The frame every screen stands in: a dark hero with the headline, a page that scrolls and never grows past a
/// reading width, and a row of buttons at the bottom that stays above the bottom bar and the keyboard.
///
/// A first screen has the business name at the top left of its hero, a pushed screen a Back link and a sheet a Close link.
struct Screen<HeroContent: View, Content: View, Bottom: View>: View {
    /// The screen's plain name. VoiceOver and the tests read it; the eye reads `headline`.
    var title: String
    var headline: String?
    var trailing: String?
    var tone: Surface
    var width: ContentWidth
    var scrolls: Bool
    var hidesHeadline: Bool
    /// Turns the screen's own buttons off while they have nothing to do, without giving up its place in the list.
    var showsKeys: Bool
    var placement: HeroPlacement
    @ViewBuilder var hero: HeroContent
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    @Environment(\.screenContext) private var context
    @Environment(\.layoutClass) private var layout
    @Environment(\.showsBottomBar) private var showsBottomBar
    @Environment(\.leaveScreen) private var leave
    @Environment(\.moneyAccount) private var account
    @Environment(\.paneSize) private var paneSize

    /// Creates a screen with more in its hero than the headline, and buttons at the bottom.
    ///
    /// `headline` is the sentence the hero shows in place of the title. `trailing` is the quiet word at the top right.
    /// `tone: .sun` makes the hero highlighter yellow. Pass `scrolls: false` when the content manages its own scrolling,
    /// and `hidesHeadline: true` when `hero` brings its own headline.
    init(_ title: String, headline: String? = nil, trailing: String? = nil, tone: Surface = .hero, width: ContentWidth = .regular,
         scrolls: Bool = true, hidesHeadline: Bool = false, showsKeys: Bool = true, placement: HeroPlacement = .top,
         @ViewBuilder hero: () -> HeroContent, @ViewBuilder content: () -> Content, @ViewBuilder bottom: () -> Bottom) {
        self.title = title
        self.headline = headline
        self.trailing = trailing
        self.tone = tone
        self.width = width
        self.scrolls = scrolls
        self.hidesHeadline = hidesHeadline
        self.showsKeys = showsKeys
        self.placement = placement
        self.hero = hero()
        self.content = content()
        self.bottom = bottom()
    }

    private var hasOwnKeys: Bool { Bottom.self != EmptyView.self && showsKeys }
    private var isUnderAddKey: Bool { context == .root && showsBottomBar }
    private var isSplit: Bool { placement == .side && layout != .compact }

    var body: some View {
        Group {
            if isSplit { split } else { stacked }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityAction(.escape) { if context != .root { leave() } }
    }

    // MARK: Layouts

    /// The hero on top of the page, both in one scroll.
    private var stacked: some View {
        Group {
            if scrolls {
                ScrollView {
                    VStack(spacing: 0) {
                        heroBand
                        page.padding(.bottom, bottomRoom)
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            } else {
                VStack(spacing: 0) {
                    heroBand
                    page.frame(maxHeight: .infinity, alignment: .top)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if hasOwnKeys { keys } }
    }

    /// The hero as a column on the left that stays put, and the page scrolling beside it.
    private var split: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ScrollView {
                    heroBody.padding(.horizontal, 40).padding(.top, 8).padding(.bottom, bottomRoom)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(width: min(446, proxy.size.width * 0.46))
                .background(tone.heroFill.ignoresSafeArea())
                .environment(\.surface, tone)
                ScrollView {
                    VStack(alignment: .leading, spacing: Metrics.sectionGap) { content }
                        .padding(.horizontal, 40)
                        .padding(.top, 24)
                        .padding(.bottom, bottomRoom)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollDismissesKeyboard(.interactively)
                .safeAreaInset(edge: .bottom, spacing: 0) { if hasOwnKeys { keys } }
            }
        }
    }

    /// Room under the last line, so it clears the bottom bar's raised dot or simply breathes.
    private var bottomRoom: CGFloat { hasOwnKeys ? 20 : isUnderAddKey ? 40 : 28 }

    // MARK: Hero

    /// The hero across the top. Its colour runs on above it, so pulling the page down shows no paper.
    private var heroBand: some View {
        heroBody
            .padding(.horizontal, Metrics.gutter)
            // An iPad's status bar is low, and the top line would sit right under it.
            .padding(.top, layout.usesSidebar ? 10 : 0)
            .padding(.bottom, 22)
            .frame(maxWidth: width.points, alignment: .leading)
            .frame(maxWidth: .infinity)
            .background { tone.heroFill.padding(.top, -1200).ignoresSafeArea(edges: .horizontal) }
            .environment(\.surface, tone)
    }

    /// The top line, the headline and whatever the screen adds under it.
    private var heroBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            topLine
            if !hidesHeadline {
                Text(headline ?? title)
                    .type(context == .sheet ? Typography.titleSmall : Typography.title)
                    .foregroundStyle(tone.ink)
                    .lineSpacing(-6)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                    .accessibilityLabel(title)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("screen-title")
            }
            hero
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The line above the headline: where the screen belongs or how to leave it, and a quiet word at the end.
    private var topLine: some View {
        HStack(alignment: .center, spacing: 12) {
            switch context {
            case .root:
                // The sidebar already names the business on a wide window.
                if !layout.usesSidebar { BusinessName(name: account?.name ?? "Skyclerk") }
            case .pushed:
                LeaveLink(title: "Back", icon: "chevron.left", identifier: "back")
            case .sheet:
                LeaveLink(title: hasOwnKeys ? "Cancel" : "Close", icon: nil, identifier: "close")
            case .pane:
                LeaveLink(title: "Close", icon: "xmark", identifier: "pane-close")
            case .embedded:
                EmptyView()
            }
            if hidesHeadline, context != .root {
                // The title has no headline to live in, so it stays here for VoiceOver and the tests.
                Text(title).accessibilityAddTraits(.isHeader).accessibilityIdentifier("screen-title").frame(width: 1, height: 1).opacity(0.01)
            }
            Spacer(minLength: 0)
            if context == .pane, let paneSize { PaneSizeLink(size: paneSize) }
            if let trailing {
                Text(trailing).type(Typography.smallStrong.sized(14)).foregroundStyle(tone.ink).lineLimit(1)
            }
        }
        .frame(minHeight: Metrics.minTap)
        .padding(.top, context == .sheet ? 10 : 0)
    }

    // MARK: Page and buttons

    /// The content under the hero, capped in width and centred.
    private var page: some View {
        VStack(alignment: .leading, spacing: Metrics.sectionGap) { content }
            .padding(.horizontal, Metrics.gutter)
            .padding(.top, 22)
            .frame(maxWidth: width.points, alignment: .leading)
            .frame(maxWidth: .infinity)
    }

    /// The row of buttons. On a first screen it keeps clear of the raised Add dot.
    private var keys: some View {
        HStack(spacing: 10) { bottom }
            .frame(maxWidth: 560, alignment: .leading)
            // Beside a hero column the page has wider margins, and the buttons line up with it.
            .padding(.horizontal, isSplit ? 40 : Metrics.gutter)
            .frame(maxWidth: isSplit ? .infinity : width.points, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.top, 10)
            .padding(.bottom, isUnderAddKey ? Metrics.addKeyRise + 8 : 10)
            .background {
                // Content fades out under the buttons instead of colliding with them.
                LinearGradient(stops: [.init(color: Theme.paper.opacity(0), location: 0), .init(color: Theme.paper, location: 0.3)],
                               startPoint: .top, endPoint: .bottom)
                    .padding(.top, -18)
                    .ignoresSafeArea(edges: .bottom)
            }
    }
}

extension Screen where HeroContent == EmptyView {
    /// Creates a screen whose hero holds only the headline, with buttons at the bottom.
    init(_ title: String, headline: String? = nil, trailing: String? = nil, tone: Surface = .hero, width: ContentWidth = .regular,
         scrolls: Bool = true, hidesHeadline: Bool = false, showsKeys: Bool = true,
         @ViewBuilder content: () -> Content, @ViewBuilder bottom: () -> Bottom) {
        self.init(title, headline: headline, trailing: trailing, tone: tone, width: width, scrolls: scrolls, hidesHeadline: hidesHeadline,
                  showsKeys: showsKeys, hero: { EmptyView() }, content: content, bottom: bottom)
    }
}

extension Screen where Bottom == EmptyView {
    /// Creates a screen with more in its hero than the headline, and no buttons of its own.
    init(_ title: String, headline: String? = nil, trailing: String? = nil, tone: Surface = .hero, width: ContentWidth = .regular,
         scrolls: Bool = true, hidesHeadline: Bool = false, placement: HeroPlacement = .top,
         @ViewBuilder hero: () -> HeroContent, @ViewBuilder content: () -> Content) {
        self.init(title, headline: headline, trailing: trailing, tone: tone, width: width, scrolls: scrolls, hidesHeadline: hidesHeadline,
                  placement: placement, hero: hero, content: content) { EmptyView() }
    }
}

extension Screen where HeroContent == EmptyView, Bottom == EmptyView {
    /// Creates a screen whose hero holds only the headline, without buttons of its own.
    init(_ title: String, headline: String? = nil, trailing: String? = nil, tone: Surface = .hero, width: ContentWidth = .regular,
         scrolls: Bool = true, hidesHeadline: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(title, headline: headline, trailing: trailing, tone: tone, width: width, scrolls: scrolls, hidesHeadline: hidesHeadline,
                  hero: { EmptyView() }, content: content) { EmptyView() }
    }
}

extension Surface {
    /// The colour of a hero in this tone.
    var heroFill: Color { self == .sun ? Theme.sun : self == .hero ? Theme.hero : Theme.paper }
}

/// The business name at the top left of a first screen. With several accounts it is a button that opens the switcher.
private struct BusinessName: View {
    var name: String

    @Environment(\.switchAccount) private var switchAccount
    @Environment(\.surface) private var surface

    var body: some View {
        if let switchAccount {
            Button { switchAccount() } label: {
                HStack(spacing: 8) {
                    label
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(surface.ink)
                }
                .frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressDimStyle())
            .accessibilityLabel("Account: \(name)")
            .accessibilityHint("Switches account")
            .accessibilityIdentifier("account-switcher")
        } else {
            label.accessibilityIdentifier("account-name")
        }
    }

    private var label: some View {
        Text(name).type(Typography.business).foregroundStyle(surface.ink).lineLimit(1)
    }
}

/// The link at the top left of a hero that leaves the screen: Back on a pushed screen, Cancel or Close in a sheet.
private struct LeaveLink: View {
    var title: String
    var icon: String?
    var identifier: String

    @Environment(\.leaveScreen) private var leave
    @Environment(\.surface) private var surface

    var body: some View {
        Button { leave() } label: {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon).font(.system(size: 14, weight: .bold)) }
                Text(title).type(Typography.bodyStrong)
            }
            .foregroundStyle(surface.ink)
            .frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityIdentifier(identifier)
    }
}

/// The link at the top right of a pane that lets it cover its list, or gives the list its room back.
private struct PaneSizeLink: View {
    var size: PaneSize
    @Environment(\.surface) private var surface

    var body: some View {
        Button { size.toggle() } label: {
            HStack(spacing: 7) {
                Image(systemName: size.isExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 13, weight: .bold))
                Text(size.isExpanded ? "Shrink" : "Expand").type(Typography.bodyStrong)
            }
            .foregroundStyle(surface.ink)
            .frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap, alignment: .trailing)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityIdentifier("pane-size")
    }
}

/// Lays its children out side by side when the window has room, and under each other when it has not.
/// Use it for sections that should become columns on a wide phone or an iPad.
struct Columns<Content: View>: View {
    var spacing: CGFloat
    @ViewBuilder var content: Content

    @Environment(\.layoutClass) private var layout

    /// Creates the columns.
    init(spacing: CGFloat = 40, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if layout == .compact {
            VStack(alignment: .leading, spacing: Metrics.sectionGap) { content }
        } else {
            HStack(alignment: .top, spacing: spacing) {
                Group(subviews: content) { columns in
                    ForEach(columns) { $0.frame(maxWidth: .infinity, alignment: .top) }
                }
            }
        }
    }
}
