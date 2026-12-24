//
// GalleryView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import SwiftUI

/// The catalogue of the design system: every type style, colour, mark and component in its states, and a sample
/// screen that puts them together.
/// Open it with `SKYCLERK_GALLERY=1`, or straight on a page with `SKYCLERK_GALLERY=<page>`.
struct GalleryView: View {
    /// The pages of the gallery. The raw value is the name `SKYCLERK_GALLERY` takes.
    enum Page: String, CaseIterable, Identifiable {
        case sample, type, colours, pen, buttons, forms, rows, groups, charts, states, overlays

        var id: String { rawValue }

        /// The page the launch options name. The names of single overlays open the overlays page.
        static var launch: Page {
            let name = LaunchOptions.gallery ?? ""
            if ["picker", "pick-one", "date", "dialog", "prompt", "loading", "toast"].contains(name) { return .overlays }
            return Page(rawValue: name) ?? .sample
        }
    }

    @State private var page = Page.launch
    @Environment(\.layoutClass) private var layout

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { strip in
                ScrollView(.horizontal, showsIndicators: false) {
                    // One view per word, so the strip can bring the chosen one into sight.
                    HStack(spacing: 8) {
                        ForEach(Page.allCases) { item in
                            WordTabs(selection: $page, segments: [Segment(item, item.rawValue.capitalized)]).id(item)
                        }
                    }
                    .padding(.horizontal, Metrics.gutter)
                }
                .onAppear { strip.scrollTo(page, anchor: .center) }
            }
            content.environment(\.screenContext, page == .sample ? .root : .embedded)
        }
        .background(Theme.paper.ignoresSafeArea())
    }

    /// The page itself.
    @ViewBuilder private var content: some View {
        switch page {
        case .sample: sample
        case .type: GalleryType()
        case .colours: GalleryColours()
        case .pen: GalleryPen()
        case .buttons: GalleryButtons()
        case .forms: GalleryForms()
        case .rows: GalleryRows()
        case .groups: GalleryGroups()
        case .charts: GalleryCharts()
        case .states: GalleryStates()
        case .overlays: GalleryOverlays()
        }
    }

    /// The sample screen inside the real shell pieces, so the whole can be compared.
    private var sample: some View {
        HStack(spacing: 0) {
            if layout.usesSidebar { Sidebar() }
            GallerySample()
                .safeAreaPadding(.bottom, layout.usesSidebar ? 0 : Metrics.barHeight)
                .environment(\.showsBottomBar, !layout.usesSidebar)
        }
        .overlay(alignment: .bottom) { if !layout.usesSidebar { BottomBar() } }
    }
}

/// A titled block of a gallery page.
struct GalleryBlock<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    /// Creates a block.
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel(title)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A piece of hero inside a page, to show how a component looks on the dark or the yellow field.
struct GalleryField<Content: View>: View {
    var surface: Surface
    @ViewBuilder var content: Content

    /// Creates a field.
    init(_ surface: Surface = .hero, @ViewBuilder content: () -> Content) {
        self.surface = surface
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(surface.heroFill)
            .environment(\.surface, surface)
    }
}

/// Every type style, set in itself.
private struct GalleryType: View {
    private static let groups: [(title: String, styles: [(name: String, sample: String, style: TypeStyle)])] = [
        ("Headlines", [
            ("display", "You made", Typography.display), ("title", "Line by line.", Typography.title),
            ("titleSmall", "New expense", Typography.titleSmall), ("headline", "A sentence that leads", Typography.headline),
            ("cardTitle", "Where it went", Typography.cardTitle), ("mini", "3 attachments", Typography.mini),
            ("choice", "All Income Expenses", Typography.choice),
        ]),
        ("Names and values", [
            ("name", "Northwind Traders", Typography.name), ("field", "Office Supplies", Typography.field),
            ("day", "23", Typography.day), ("slip", "Paid by check", Typography.slip),
        ]),
        ("Quiet italics", [
            ("business", "Juniper Studio", Typography.business), ("verb", "paid you", Typography.verb),
            ("label", "came in", Typography.label), ("labelSmall", "Amount", Typography.labelSmall),
        ]),
        ("Running text", [
            ("body", "Every dollar in and out", Typography.body), ("bodyStrong", "Contract Labor", Typography.bodyStrong),
            ("small", "You can change it later.", Typography.small), ("smallStrong", "Reports", Typography.smallStrong),
            ("meta", "Dec 15 · Office Supplies", Typography.meta), ("weekday", "Wed", Typography.weekday),
            ("chip", "Client A", Typography.chip), ("tab", "Ledger", Typography.tab),
        ]),
        ("Buttons", [
            ("buttonBig", "Save expense", Typography.buttonBig), ("buttonMain", "Edit", Typography.buttonMain),
            ("button", "Share", Typography.button), ("buttonSmall", "Switch", Typography.buttonSmall),
        ]),
        ("Money", [
            ("figure", "$63", Typography.figure), ("moneyHuge", "$420", Typography.moneyHuge),
            ("moneyBig", "$12,851.60", Typography.moneyBig), ("money", "$1,243.70", Typography.money),
            ("moneySmall", "$486.35", Typography.moneySmall),
        ]),
        ("Pen", [("hand", "biggest sale this month", Typography.hand), ("handSmall", "today", Typography.handSmall)]),
    ]

    var body: some View {
        Screen("Type", headline: "Said out loud.", width: .regular) {
            ForEach(Self.groups, id: \.title) { group in
                RowGroup(group.title) {
                    ForEach(group.styles, id: \.name) { item in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(item.name).type(Typography.label).foregroundStyle(Theme.ink2).frame(width: Metrics.labelWidth, alignment: .leading)
                            Text(item.sample).type(item.style).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.5)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }
}

/// Every colour with its name, in the mode the device is in.
private struct GalleryColours: View {
    private static let groups: [(title: String, colours: [(name: String, colour: Color)])] = [
        ("Page", [("paper", Theme.paper), ("sheet", Theme.sheet), ("panel", Theme.panel), ("note", Theme.note), ("noteEdge", Theme.noteEdge),
                  ("rule", Theme.rule), ("rule2", Theme.rule2), ("dashed", Theme.dashed)]),
        ("Text and pen", [("ink", Theme.ink), ("ink2", Theme.ink2), ("pen", Theme.pen), ("green", Theme.green), ("red", Theme.red)]),
        ("Marker", [("sun", Theme.sun), ("onSun", Theme.onSun), ("sky", Theme.sky), ("sky2", Theme.sky2), ("blush", Theme.blush),
                    ("wash", Theme.wash), ("tag", Theme.tag), ("onTag", Theme.onTag)]),
        ("Hero", [("hero", Theme.hero), ("heroInk", Theme.heroInk), ("heroInk2", Theme.heroInk2), ("heroPen", Theme.heroPen),
                  ("heroIn", Theme.heroIn), ("heroOut", Theme.heroOut), ("heroField", Theme.heroField), ("heroFieldInk", Theme.heroFieldInk)]),
        ("Bars", [("barUp", Theme.barUp), ("barBest", Theme.barBest), ("barDown", Theme.barDown)]),
        ("Buttons and shell", [("button", Theme.button), ("onButton", Theme.onButton), ("nav", Theme.nav), ("navInk", Theme.navInk),
                               ("navDim", Theme.navDim), ("navEdge", Theme.navEdge), ("avatarRing", Theme.avatarRing),
                               ("avatarEdge", Theme.avatarEdge), ("scrim", Theme.scrim)]),
    ]

    var body: some View {
        Screen("Colours", headline: "Paper, slate, one loud yellow.", width: .wide) {
            ForEach(Self.groups, id: \.title) { group in
                GalleryBlock(group.title) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12, alignment: .top)], alignment: .leading, spacing: 14) {
                        ForEach(group.colours, id: \.name) { item in
                            VStack(alignment: .leading, spacing: 5) {
                                item.colour.frame(height: 48).sheetBox(.clear)
                                Text(item.name).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(1).minimumScaleFactor(0.8)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// The highlighter, the pen and the small marks.
private struct GalleryPen: View {
    private static let names = ["Acme Design", "Cascade Hosting", "Jane Doe", "Delta Airlines", "Office Depot", "Marcus Lee"]

    var body: some View {
        Screen("Pen", headline: "Marked up by hand.", width: .wide) {
            HStack(spacing: 14) {
                Text("chosen").type(Typography.bodyStrong).foregroundStyle(Theme.heroInk).padding(.horizontal, 13).frame(height: 30).looped()
                HandNote("one remark per screen", turn: -2)
            }
            .padding(.top, 14)
        } content: {
            Columns {
                GalleryBlock("Highlighter") {
                    Text("The one important thing").type(Typography.cardTitle).foregroundStyle(Theme.onSun).marked().padding(.leading, 8)
                    Figure("$2,176.12")
                    Figure("\u{2212}$840.00", style: Typography.moneyHuge.sized(48), isMarked: false)
                }
                GalleryBlock("Pen marks") {
                    HStack(spacing: 22) { PenSign(.tick); PenSign(.cross); PenSign(.wait); PenSign(.tally); AddDot(size: 44) }
                    HStack(spacing: 18) {
                        Text("Year").type(Typography.bodyStrong).foregroundStyle(Theme.ink).padding(.horizontal, 13).frame(height: 30).looped()
                        PenArrow(from: UnitPoint(x: 0.05, y: 0.3), bend: UnitPoint(x: 0.5, y: 0.1), to: UnitPoint(x: 0.92, y: 0.75)).frame(width: 34, height: 22)
                        HandNote("biggest sale")
                    }
                    PenUnderline().frame(width: 120)
                    HStack(spacing: 20) { PenWord("Pending", .blue); PenWord("Processed", .green, lands: true); PenWord("Rejected", .red) }
                }
            }
            Columns {
                GalleryBlock("Labels and tags") {
                    HStack(spacing: 10) { LabelChip("Client A"); LabelChip("Marketing"); Tag("3 new") }
                    HStack(spacing: 16) { DayMark(date: Date()); DayMark(date: GallerySample.day(5)) }
                }
                GalleryBlock("Stickers") {
                    HStack(spacing: 9) { ForEach(Self.names, id: \.self) { Avatar(name: $0) } }
                    HStack(spacing: 14) {
                        Avatar(name: "Acme Design", size: .large)
                        Avatar(name: "Jane Doe", size: .small)
                        ReceiptThumb(.plain); ReceiptThumb(.reading); ReceiptThumb(.unreadable)
                    }
                    .padding(.leading, 4)
                }
            }
            GalleryBlock("Money") {
                HStack(spacing: 16) { MoneyText(123.45); MoneyText(-1200); MoneyText(63.18, sign: .none); MoneyText(0) }
                GalleryField {
                    HStack(spacing: 16) { MoneyText(123.45); MoneyText(-1200); MoneyText(63.18, tone: .inherit).foregroundStyle(Theme.heroInk) }
                }
            }
            GalleryBlock("Snap counter") {
                GalleryField(.sun) {
                    SnapCounter(used: 3, limit: 100, period: "this month")
                    SnapCounter(used: 128, limit: nil, period: "this month")
                }
            }
        }
    }
}
#endif
