//
// ImagePreparer.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import UIKit

/// Turns a photo into what the server accepts.
enum ImagePreparer {
    static let maxWidth: CGFloat = 1200
    static let quality: CGFloat = 0.8

    /// Draws the photo upright at up to 1200 pixels wide and packs it as JPEG. The server rejects HEIC and
    /// its thumbnails ignore the rotation flag, so both have to be settled here.
    @concurrent
    static func prepare(_ image: UIImage) async -> UploadImage? {
        render(image).map { UploadImage(jpeg: $0) }
    }

    /// The drawing itself.
    static func render(_ image: UIImage) -> Data? {
        let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        guard pixels.width > 0, pixels.height > 0 else { return nil }
        let ratio = min(1, maxWidth / pixels.width)
        let size = CGSize(width: (pixels.width * ratio).rounded(), height: (pixels.height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: quality) { context in
            // Transparent PNGs would otherwise turn black.
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
