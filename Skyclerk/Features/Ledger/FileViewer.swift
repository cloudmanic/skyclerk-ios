//
// FileViewer.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import QuickLook
import SwiftUI

/// The file shown full screen. The system's viewer zooms pictures, pages through PDFs and shares both, but it needs
/// the file on this device.
struct FileViewer {
    /// The file on screen, or nil.
    var url: URL?

    /// Downloads a file to a folder of its own, under its own name, so sharing it gives it that name.
    static func fetch(_ file: Attachment) async throws -> URL {
        guard let link = file.url else { throw FileIntake.unreadable }
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        let data: Data
        let response: URLResponse
        do { (data, response) = try await session.data(from: link) } catch { throw APIError.network }
        // Sample files come from disk and have no status.
        if let status = (response as? HTTPURLResponse)?.statusCode, status != 200 { throw FileIntake.unreadable }
        let folder = FileManager.default.temporaryDirectory.appending(path: "viewer-\(UUID().uuidString)")
        let target = folder.appending(path: fileName(for: file))
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: target, options: .completeFileProtection)
        } catch {
            throw FileIntake.unreadable
        }
        return target
    }

    /// Removes a file after it was shown, since it is private and only a copy.
    static func discard(_ url: URL) { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

    /// A safe name with the ending the viewer goes by.
    static func fileName(for file: Attachment) -> String {
        let name = file.name.replacing("/", with: "-").trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        let ending = file.contentType.split(separator: "/").last.map(String.init) ?? "jpeg"
        let base = name.isEmpty ? "file" : name
        return (base as NSString).pathExtension.isEmpty ? "\(base).\(ending)" : base
    }
}

/// How long the links to files can be trusted.
enum AttachmentLinks {
    /// The server's links last five minutes; the last one is kept in reserve for a slow connection.
    static let lifetime: TimeInterval = 4 * 60

    /// Whether links loaded then may no longer work now.
    static func areStale(loadedAt: Date, now: Date = Date()) -> Bool { now.timeIntervalSince(loadedAt) > lifetime }
}
