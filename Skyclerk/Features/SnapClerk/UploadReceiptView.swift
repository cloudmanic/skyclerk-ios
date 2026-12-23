//
// UploadReceiptView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Collects a receipt photo and its details. Placeholder.
struct UploadReceiptView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        FormPage(background: .white) {
            FormTitle(text: Text("Upload Receipt"), size: 30, color: Palette.uploadText, icon: .receiptGray)
        } footer: {
            BackFooter { app.router.back() }
        }
    }
}
