//
// ReceiptFile.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import UIKit

/// Turns whatever the user chose into something the server takes.
enum ReceiptFile {
    /// Reads a file from the Files app, which hands out its files only while access is held.
    @concurrent
    static func read(_ url: URL) async throws(APIError) -> UploadFile {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw unreadable }
        return try await read(data, name: url.lastPathComponent)
    }

    /// Keeps a PDF as it is and redraws any picture as an upright JPEG, because the server refuses HEIC and its
    /// thumbnails ignore a photo's rotation.
    @concurrent
    static func read(_ data: Data, name: String) async throws(APIError) -> UploadFile {
        if !data.starts(with: Data("%PDF".utf8)), let image = UIImage(data: data) {
            guard let photo = await ImagePreparer.prepare(image) else { throw unreadable }
            return UploadFile(photo)
        }
        return try UploadFile(data: data, name: name)
    }

    /// The error for a file that cannot be opened.
    static let unreadable = APIError.server(status: 400, message: "We could not read that file. Please try another one.", fields: [:])
}
