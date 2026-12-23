//
// HomeTestEvent.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import UIKit

/// Lets the UI tests of Home play what other screens do when they finish, without going through those screens.
enum HomeTestEvent {
    /// Runs the event named in the launch environment, once the lists have loaded.
    @MainActor
    static func run(in app: AppModel) async {
        guard let name = LaunchOptions.homeEvent else { return }
        while !(app.ledger.hasLoaded && app.receipts.hasLoaded) {
            guard (try? await Task.sleep(for: .milliseconds(100))) != nil else { return }
        }
        // Leaves the test time to open another tab before a toast comes and goes.
        try? await Task.sleep(for: .seconds(2.5))
        switch name {
        case "saved": app.ledgerEntryCreated()
        case "deleted": app.ledgerEntryDeleted()
        case "subscribed": app.subscriptionUpdated()
        case "uploading": app.submitReceipt(ReceiptUpload(image: UploadImage(jpeg: picture()), note: "", category: "Meals", labels: []))
        default: break
        }
    }

    /// A small drawn receipt.
    private static func picture() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 300, height: 400)).jpegData(withCompressionQuality: 0.8) { context in
            UIColor.brown.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 300, height: 400))
            UIColor.white.setFill()
            context.fill(CGRect(x: 60, y: 60, width: 180, height: 280))
        }
    }
}
#endif
