//
// ReceiptPicture.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The small picture at the front of a receipt row, cut like a contact's avatar. A plain square stands in while it loads or when there is none.
struct ReceiptPicture: View {
    var receipt: Receipt
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 34, height: 34, alignment: .top)
                    .clipShape(RoundedRectangle(cornerRadius: Metrics.Radius.avatar))
                    .overlay { RoundedRectangle(cornerRadius: Metrics.Radius.avatar).strokeBorder(Theme.rule, lineWidth: Metrics.Border.rule) }
                    .padding(2)
            } else {
                ReceiptThumb(receipt.state == .pending ? .reading : receipt.state == .rejected ? .unreadable : .plain)
            }
        }
        .accessibilityHidden(true)
        .task(id: receipt.file.id) { image = await ReceiptPictureCache.image(for: receipt) }
    }
}

/// Keeps pictures by file, because their links are different after every reload.
@MainActor
enum ReceiptPictureCache {
    private static let images: NSCache<NSNumber, UIImage> = {
        let cache = NSCache<NSNumber, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    /// The picture from the upload in progress, from memory or from the server. Nil when it cannot be loaded.
    static func image(for receipt: Receipt) async -> UIImage? {
        if let data = receipt.localImage { return await shrink(data) }
        let key = NSNumber(value: receipt.file.id)
        if let known = images.object(forKey: key) { return known }
        guard let url = receipt.file.thumbnailURL, let data = try? await ReceiptDocument.download(url),
              let image = await shrink(data) else { return nil }
        images.setObject(image, forKey: key)
        return image
    }

    /// Shrinks off the main thread, since a fresh photo is far larger than its row.
    private static func shrink(_ data: Data) async -> UIImage? {
        guard let full = UIImage(data: data) else { return nil }
        let scale = 150 / max(1, min(full.size.width, full.size.height))
        guard scale < 1 else { return full }
        return await full.byPreparingThumbnail(ofSize: CGSize(width: full.size.width * scale, height: full.size.height * scale))
    }
}
