//
// ReceiptScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One Snap!Clerk receipt and its status. A placeholder until the screen is built.
struct ReceiptScreen: View {
    var receiptID: Int

    var body: some View {
        Screen("Receipt", trailing: "#\(receiptID)") {
            PlaceholderNote()
        }
    }
}
