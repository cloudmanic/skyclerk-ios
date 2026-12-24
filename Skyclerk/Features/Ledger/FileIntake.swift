//
// FileIntake.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import UIKit

/// Turns what the user picked into files the server accepts.
enum FileIntake {
    /// Reads a file from the Files app. Pictures of a kind the server refuses, such as HEIC, become JPEGs.
    @concurrent
    static func read(_ url: URL) async throws -> UploadFile {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        // The size is checked first, so a huge file is not loaded only to be refused.
        let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        if let size, size > UploadFile.maxBytes { throw tooLarge }
        guard let data = try? Data(contentsOf: url) else { throw unreadable }
        do {
            return try UploadFile(data: data, name: url.lastPathComponent)
        } catch {
            guard data.count <= UploadFile.maxBytes, let image = UIImage(data: data), let jpeg = await ImagePreparer.prepare(image) else { throw error }
            return try UploadFile(data: jpeg.jpeg, name: url.deletingPathExtension().lastPathComponent + ".jpeg")
        }
    }

    /// Prepares a photo from the library or the camera.
    @concurrent
    static func read(photo: Data) async throws -> UploadFile {
        guard let image = UIImage(data: photo), let jpeg = await ImagePreparer.prepare(image) else { throw unreadable }
        return UploadFile(jpeg)
    }

    /// The server's own words for a file over its limit.
    private static let tooLarge = APIError.server(status: 400, message: "We have a 50MB upload limit.", fields: [:])
    /// What to say when a file cannot be opened.
    static let unreadable = APIError.server(status: 0, message: "This file could not be read.", fields: [:])
}
