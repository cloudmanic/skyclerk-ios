//
// Theme.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI
import UIKit

/// Every colour of the "Closing Time" look, each with its light and dark value. Screens never write a hex value.
enum Theme {
    /// The screen behind everything.
    static let paper = Color(light: 0xF4F3EF, dark: 0x1B2125)
    /// The face of cards, fields and the bottom bar.
    static let card = Color(light: 0xFFFFFF, dark: 0x272F32)
    /// Main text.
    static let ink = Color(light: 0x272F32, dark: 0xF4F3EF)
    /// Running text that is a step quieter than ink.
    static let ink2 = Color(light: 0x333E41, dark: 0xDFE3E4)
    /// Secondary text. Still passes 4.5:1 on paper and on cards.
    static let mute = Color(light: 0x4B4B4B, dark: 0xC3CACC)
    /// Borders of cards, fields and chips. Pale in the dark, where an ink line would vanish.
    static let line = Color(light: 0x272F32, dark: 0x6B797E)
    /// Borders and hard shadows of keys and of anything sun yellow. Darker than the background in both modes.
    static let keyLine = Color(light: 0x272F32, dark: 0x0D1113)
    /// The thin rule between rows.
    static let hairline = Color(light: 0xDCDCDB, dark: 0x3D494D)
    /// Dashed outlines of things that are not there yet.
    static let dashed = Color(light: 0x898989, dark: 0x6B797E)

    /// The one loud colour: the main action, the current thing, the sign.
    static let sun = Color(hex: 0xFED24F)
    /// Text and icons on sun yellow, in both modes.
    static let onSun = Color(hex: 0x272F32)

    /// The dark card for the big numbers. It stays ink in both modes.
    static let till = Color(hex: 0x272F32)
    /// The till's own outline, which only shows in the dark.
    static let tillEdge = Color(light: 0x272F32, dark: 0x3D494D)
    /// Small labels on the till.
    static let sky = Color(hex: 0xB9D6DB)
    /// The sunken boxes on the till, such as the counter's digits.
    static let well = Color(hex: 0x1B2125)
    /// The empty part of a meter on the till.
    static let track = Color(hex: 0x4B575B)

    /// Category bars and other quiet data marks.
    static let slate = Color(light: 0x2F6176, dark: 0x91C2DB)
    /// Links and the "pending" stamp.
    static let blue = Color(light: 0x2E6EA5, dark: 0x91C2DB)
    /// Losses, errors and the "rejected" stamp.
    static let red = Color(light: 0xA94438, dark: 0xE9958B)
    /// Income and the "processed" stamp.
    static let green = Color(light: 0x46702C, dark: 0xA5D38A)

    /// The warm face of a note card.
    static let note = Color(light: 0xF9F7E5, dark: 0x35392D)
    /// The header strip of a group that is not the current one.
    static let strip = Color(light: 0xE8E7E3, dark: 0x333E41)

    /// The face of a plain key.
    static let keyFace = Color(light: 0xFFFFFF, dark: 0x3A464A)
    /// The face of an ink key, which turns pale in the dark so it still stands out.
    static let inkFace = Color(light: 0x272F32, dark: 0xF4F3EF)
    /// Text on an ink key.
    static let onInk = Color(light: 0xFFFFFF, dark: 0x272F32)
    /// The face of a key that destroys something.
    static let danger = Color(hex: 0xA94438)

    /// Month bars on the till: a good month, a bad one and the line between them.
    static let barUp = Color(hex: 0xB9D6DB)
    static let barDown = Color(hex: 0xD4756A)
    static let barBase = Color(hex: 0x5B686C)

    /// The veil behind sheets and dialogs.
    static let scrim = Color(hex: 0x0D1113).opacity(0.55)

    /// Background and text pairs for avatars without a picture. Each pair passes 4.5:1.
    static let avatarColors: [(face: Color, text: Color)] = [
        (Color(hex: 0x8E24AA), .white), (Color(hex: 0x26C6DA), Color(hex: 0x272F32)), (Color(hex: 0xF57C00), Color(hex: 0x272F32)),
        (Color(hex: 0x00897B), .white), (Color(hex: 0xC62828), .white), (Color(hex: 0x3949AB), .white),
        (Color(hex: 0x1A237E), .white), (Color(hex: 0x7CB342), Color(hex: 0x272F32)),
    ]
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
