//
// Theme.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI
import UIKit

/// Every colour of the "Marked Up" look, each with its light and dark value. Screens never write a hex value.
enum Theme {
    /// The page behind everything.
    static let paper = Color(light: 0xF4F3EF, dark: 0x1B2125)
    /// A sheet lying on the page: fields, file tiles, the open row of a table.
    static let sheet = Color(light: 0xFFFFFF, dark: 0x272F32)
    /// A quiet grey field, for something that is not there yet.
    static let panel = Color(light: 0xE8E7E3, dark: 0x333E41)
    /// Main text.
    static let ink = Color(light: 0x272F32, dark: 0xF4F3EF)
    /// Secondary text. Still passes 4.5:1 on the page and on sheets.
    static let ink2 = Color(light: 0x4B4B4B, dark: 0xC3CBCD)
    /// The thin rule between rows.
    static let rule = Color(light: 0x272F32, dark: 0xF4F3EF).opacity(0.16)
    /// The firm rule that opens a list, and the outline of a plain button.
    static let rule2 = Color(light: 0x272F32, dark: 0xF4F3EF)
    /// Dashed outlines of things that are not there yet.
    static let dashed = Color(light: 0x4B4B4B, dark: 0xC3CBCD)

    /// The dark field at the top of a screen. It is slate in both modes.
    static let hero = Color(hex: 0x272F32)
    /// Text on the hero.
    static let heroInk = Color.white
    /// Quieter text on the hero.
    static let heroInk2 = Color(hex: 0xDFE4E5)
    /// Pen marks and notes on the hero.
    static let heroPen = Color(hex: 0x91C2DB)
    /// Money that came in, on the hero.
    static let heroIn = Color(hex: 0x9BBC7F)
    /// Money that went out, on the hero.
    static let heroOut = Color(hex: 0xE59A90)
    /// A field on the hero, such as the search box.
    static let heroField = Color(light: 0xFFFFFF, dark: 0x1B2125)
    /// Text in a field on the hero.
    static let heroFieldInk = Color(light: 0x272F32, dark: 0xF4F3EF)

    /// The blue pen: notes, loops, arrows and links.
    static let pen = Color(light: 0x2E6EA5, dark: 0x91C2DB)
    /// Income and things that went well.
    static let green = Color(light: 0x527830, dark: 0x9BBC7F)
    /// Expenses, errors and things that destroy.
    static let red = Color(light: 0xCB0D0D, dark: 0xE59A90)

    /// The highlighter. The one loud colour: the figure a screen is about, the chosen thing, the Add dot.
    static let sun = Color(hex: 0xFED24F)
    /// Text and icons on the highlighter, in both modes.
    static let onSun = Color(hex: 0x272F32)
    /// Money that came in, on the highlighter.
    static let sunIn = Color(hex: 0x2F5F12)
    /// Money that went out, on the highlighter.
    static let sunOut = Color(hex: 0xA80F0F)
    /// The pale blue of label tags and of the income swipes.
    static let sky = Color(hex: 0xB9D6DB)
    /// The deeper blue of a swipe on the hero.
    static let sky2 = Color(hex: 0x91C2DB)

    /// Month bars: a good month, the best one and a bad one.
    static let barUp = Color(hex: 0x6D934D)
    static let barBest = Color(light: 0x517C35, dark: 0x9BBC7F)
    static let barDown = Color(light: 0xA94438, dark: 0xD4756A)
    /// The red swipe behind a spending category.
    static let blush = Color(light: 0xD4756A, dark: 0xA94438).opacity(0.5)
    /// The green swipe behind an income category.
    static let leaf = Color(light: 0x8FB673, dark: 0x4C7030).opacity(0.6)

    /// The face of a label tag and the text on it.
    static let tag = Color(light: 0xB9D6DB, dark: 0x2F6176)
    static let onTag = Color(light: 0x1B2125, dark: 0xFFFFFF)

    /// The bottom bar and the sidebar, with their lit and unlit text.
    static let nav = Color(hex: 0x272F32)
    static let navInk = Color.white
    static let navDim = Color(hex: 0xC3CBCD)
    /// The line that parts the bar from a dark page.
    static let navEdge = Color(light: 0x272F32, dark: 0x3D494D)

    /// A paper slip for a note, and the strip down its left side.
    static let note = Color(light: 0xF9F7E5, dark: 0x333E41)
    static let noteEdge = Color(light: 0xE4DFA9, dark: 0x4A585C)

    /// The face of the main button, which turns pale in the dark so it still stands out, and the text on it.
    static let button = Color(light: 0x272F32, dark: 0xF4F3EF)
    static let onButton = Color(light: 0xFFFFFF, dark: 0x1B2125)

    /// The white edge that makes an avatar a sticker, and the hairline around that edge.
    static let avatarRing = Color(light: 0xFFFFFF, dark: 0xF4F3EF)
    static let avatarEdge = Color(light: 0x272F32, dark: 0x000000).opacity(0.25)

    /// The veil behind sheets and dialogs.
    static let scrim = Color(hex: 0x0D1113).opacity(0.55)

    /// Background and text pairs for avatars without a picture. Each pair passes 4.5:1.
    static let avatarColors: [(face: Color, text: Color)] = [
        (Color(hex: 0x8E24AA), .white), (Color(hex: 0x26C6DA), Color(hex: 0x272F32)), (Color(hex: 0xF57C00), Color(hex: 0x272F32)),
        (Color(hex: 0x00897B), .white), (Color(hex: 0xC62828), .white), (Color(hex: 0x3949AB), .white),
        (Color(hex: 0x1A237E), .white), (Color(hex: 0x7CB342), Color(hex: 0x272F32)),
    ]
}

/// What a view sits on, so text, pen marks and money can pick colours that read there.
enum Surface: Sendable {
    /// The page or a sheet.
    case paper
    /// The dark field at the top of a screen.
    case hero
    /// A field of highlighter yellow, as on Snap!Clerk.
    case sun

    /// Main text.
    var ink: Color { self == .paper ? Theme.ink : self == .hero ? Theme.heroInk : Theme.onSun }
    /// Secondary text.
    var ink2: Color { self == .paper ? Theme.ink2 : self == .hero ? Theme.heroInk2 : Theme.onSun }
    /// Pen marks, notes and links.
    var pen: Color { self == .paper ? Theme.pen : self == .hero ? Theme.heroPen : Theme.onSun }
    /// Money that came in.
    var moneyIn: Color { self == .paper ? Theme.green : self == .hero ? Theme.heroIn : Theme.sunIn }
    /// Money that went out.
    var moneyOut: Color { self == .paper ? Theme.red : self == .hero ? Theme.heroOut : Theme.sunOut }
    /// An amount by the way its money went, or main text when it went neither way.
    func money(_ flow: MoneyFlow?) -> Color { flow == .incoming ? moneyIn : flow == .outgoing ? moneyOut : ink }
    /// The thin rule between rows.
    var rule: Color { self == .paper ? Theme.rule : self == .hero ? Color.white.opacity(0.2) : Theme.onSun.opacity(0.25) }
    /// A field's face and the text in it.
    var field: Color { self == .paper ? Theme.sheet : self == .hero ? Theme.heroField : Color.white }
    var fieldInk: Color { self == .paper ? Theme.ink : self == .hero ? Theme.heroFieldInk : Theme.onSun }
}

extension EnvironmentValues {
    /// The surface below. A hero sets its own.
    @Entry var surface = Surface.paper
}

extension Color {
    /// A colour from a hex number such as 0xFED24F.
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    /// A colour that follows light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    /// A colour from a hex number such as 0xFED24F.
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
