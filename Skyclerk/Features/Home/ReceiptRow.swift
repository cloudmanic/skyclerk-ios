//
// ReceiptRow.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One receipt: its picture, date, what it was for and its status. Tapping it does nothing.
struct ReceiptRow: View {
    var receipt: Receipt

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ReceiptThumbnail(receipt: receipt)
            RowDate(date: receipt.createdAt).frame(width: 74, alignment: .leading).padding(.leading, 12)
            RowNames(name: receipt.contact, category: receipt.category)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 12)
            // Wide badges run past the column, up to the edge of the screen.
            StatusBadge(status: receipt.status)
                .fixedSize()
                .frame(width: 86.5, alignment: .leading)
                .padding(.top, 4)
        }
        .padding(.leading, 12)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("receipt-\(receipt.id)")
    }
}

/// The colored status. It looks like a button in the hybrid but has no action.
private struct StatusBadge: View {
    var status: String

    var body: some View {
        Text(status)
            .ionicFont(13, .medium, tight: true)
            .foregroundStyle(.white)
            .padding(.horizontal, 11.7)
            .frame(height: 27.3)
            .background(color, in: .rect(cornerRadius: 6, style: .circular))
    }

    /// Anything that is neither waiting nor refused counts as done.
    private var color: Color {
        switch status {
        case "Pending": Palette.warning
        case "Rejected": Palette.danger
        default: Palette.success
        }
    }
}

/// The receipt's picture, square and cropped.
private struct ReceiptThumbnail: View {
    var receipt: Receipt
    @State private var image: UIImage?

    var body: some View {
        Color.clear
            .overlay { if let image { Image(uiImage: image).resizable().scaledToFill() } }
            .frame(width: 48, height: 48)
            .clipped()
            .accessibilityHidden(true)
            .task(id: receipt.file.thumbnailURL) { image = await ThumbnailCache.image(for: receipt) }
    }
}

/// Keeps pictures by file, because their links expire and change with every reload.
@MainActor
enum ThumbnailCache {
    private static let images: NSCache<NSNumber, UIImage> = {
        let cache = NSCache<NSNumber, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    /// The picture from memory, from the upload in progress, or from the server. Nil when it cannot be loaded.
    static func image(for receipt: Receipt) async -> UIImage? {
        if let data = receipt.localImage { return await decode(data) }
        let key = NSNumber(value: receipt.file.id)
        if let known = images.object(forKey: key) { return known }
        guard let url = receipt.file.thumbnailURL,
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let image = await decode(data) else { return nil }
        images.setObject(image, forKey: key)
        return image
    }

    /// Shrinks away from the main thread; a fresh photo is far larger than its 48 points.
    private static func decode(_ data: Data) async -> UIImage? {
        guard let full = UIImage(data: data) else { return nil }
        let side = 48 * 3 / max(1, min(full.size.width, full.size.height))
        return await full.byPreparingThumbnail(ofSize: CGSize(width: full.size.width * side, height: full.size.height * side))
    }
}
