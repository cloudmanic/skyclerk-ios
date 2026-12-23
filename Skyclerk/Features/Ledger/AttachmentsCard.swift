//
// AttachmentsCard.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The thumbnails of an entry's files. The more there are, the smaller they get.
struct AttachmentsCard: View {
    var files: [Attachment]
    var onOpen: (Attachment) -> Void

    var body: some View {
        let size = Self.thumbnailSize(count: files.count)
        LazyVGrid(columns: [GridItem(.adaptive(minimum: size, maximum: size), spacing: 10)], alignment: .leading, spacing: 10) {
            ForEach(files.indices, id: \.self) { index in
                Button { onOpen(files[index]) } label: { AttachmentThumbnail(url: files[index].thumbnailURL, size: size) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(files[index].name)
                    .accessibilityIdentifier("attachment-\(index)")
            }
        }
        .padding(5)
        .entryCard()
    }

    /// The side of each square thumbnail.
    static func thumbnailSize(count: Int) -> CGFloat {
        switch count {
        case ...1: 100
        case 2: 75
        default: 50
        }
    }
}

/// One square picture, filled and cropped from its top left corner the way a CSS background is.
private struct AttachmentThumbnail: View {
    var url: URL?
    var size: CGFloat

    var body: some View {
        AsyncImage(url: url) { image in
            image.resizable().scaledToFill()
        } placeholder: {
            Color.clear
        }
        .frame(width: size, height: size, alignment: .topLeading)
        .clipped()
        .contentShape(Rectangle())
    }
}
