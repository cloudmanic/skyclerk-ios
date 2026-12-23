//
// Palette.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

extension Color {
    /// A color from its web notation, e.g. `Color(hex: 0x141414)`.
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// Every color the hybrid paints, named by use.
enum Palette {
    // Page backgrounds
    static let page = Color(hex: 0x232323)
    static let popupPage = Color(hex: 0x404040)
    static let darkPage = Color(hex: 0x141414)
    static let settingsPage = Color(hex: 0xF2F2F2)
    static let introBottom = Color(hex: 0x242424)
    static let introBorder = Color(hex: 0x393939)
    static let paywallPage = Color(hex: 0x313131)
    static let paywallCard = Color(hex: 0x3F3F3F)
    static let paywallCardHead = Color(hex: 0x1B2125)
    static let paywallRule = Color(hex: 0x999999)

    // Bars and cards
    static let bar = Color(hex: 0x2C2C2C)
    static let barTopBorder = Color(hex: 0x373737)
    /// #141414 under the 3% white wash the hybrid lays over it.
    static let formCard = Color(hex: 0x1B1B1B)
    static let buttonBorder = Color(hex: 0x141414)

    // Text
    static let formLabel = Color(hex: 0xBCBCBC)
    static let incomeTitle = Color(hex: 0xB8CDA3)
    static let expenseTitle = Color(hex: 0xBCBCBC)
    static let link = Color(hex: 0xB2D6EC)
    static let footerText = Color(hex: 0xF4F5F8)
    static let secondaryText = Color(hex: 0x606060)
    static let categoryLink = Color(hex: 0x1181C3)
    static let tileCaption = Color(hex: 0xB4B4B4)
    static let uploadText = Color(hex: 0xA2A9AE)
    static let uploadButtonText = Color(hex: 0x43494E)
    static let searchCaption = Color(hex: 0x959595)
    static let firstRun = Color(hex: 0x808080)
    static let profitLabel = Color(hex: 0x8C8C8C)
    static let cardText = Color(hex: 0x666666)
    static let noteText = Color(hex: 0xA6A6A6)

    // Segments
    static let segmentSelected = Color(hex: 0x494949)
    static let segmentSelectedText = Color(hex: 0xCCCCCC)
    static let segmentText = Color(hex: 0x808080)

    // Tables
    static let tableHeader = Color(hex: 0xCDCDCD)
    static let accountBar = Color(hex: 0xF2F2F2)
    static let accountBarText = Color(hex: 0x262626)
    static let rowBorder = Color(hex: 0xCBCBCB)
    static let row = Color.white
    static let alternateRow = Color(hex: 0xF7F7F7)
    static let field = Color(hex: 0xEAEAEA)
    static let incomeDot = Color(hex: 0x698451)
    static let expenseRed = Color(hex: 0xB7433F)
    static let hairline = Color(hex: 0xC8C7CC)

    // Controls
    static let tile = Color(hex: 0x3B3B3B)
    static let tilePressed = Color(hex: 0x313131)
    static let checkRow = Color(hex: 0x2A2A2A)
    static let checkRowSelected = Color(hex: 0x474747)
    static let yellowInk = Color(hex: 0x1E1E1E)
    static let medium = Color(hex: 0x494949)

    // Ionic's own colors
    static let primary = Color(hex: 0x3880FF)
    static let success = Color(hex: 0x10DC60)
    static let warning = Color(hex: 0xFFCE00)
    static let danger = Color(hex: 0xF04141)
}
