//
// ShareSheet.swift
//
// Created on 2026-12-26.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

extension View {
    /// Opens the system's share sheet as soon as there is a file, then sets it back to nil. For a file that has to be
    /// fetched first; `ShareLink` needs its item before the tap and cannot say that fetching it failed.
    func shareSheet(file: Binding<URL?>) -> some View { background(ShareSheetAnchor(file: file).accessibilityHidden(true)) }
}

/// An invisible controller behind a button. It opens the sheet, and on an iPad the sheet points at it.
private struct ShareSheetAnchor: UIViewControllerRepresentable {
    @Binding var file: URL?

    /// Creates the empty controller.
    func makeUIViewController(context: Context) -> UIViewController {
        let anchor = UIViewController()
        anchor.view.backgroundColor = .clear
        anchor.view.isUserInteractionEnabled = false
        return anchor
    }

    /// Opens the sheet for a new file.
    func updateUIViewController(_ anchor: UIViewController, context: Context) {
        guard let file, anchor.presentedViewController == nil else { return }
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        // An iPad shows it as a popover, which must have a place to point at.
        sheet.popoverPresentationController?.sourceView = anchor.view
        sheet.popoverPresentationController?.sourceRect = anchor.view.bounds
        anchor.present(sheet, animated: true) { self.file = nil }
    }
}
