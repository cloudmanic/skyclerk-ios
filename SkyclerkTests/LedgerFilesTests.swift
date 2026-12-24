//
// LedgerFilesTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The files of the entry in the editor.
@MainActor
struct LedgerFilesTests {
    /// The smallest thing the server would take for a PDF.
    private nonisolated static let pdf = Data("%PDF-1.4".utf8)

    /// Files go out one at a time and in order, and a refused one says why.
    @Test func sending() async {
        let files = EntryFiles(saved: [Attachment(id: 1, name: "old.jpg")])
        var running = 0
        var order: [String] = []
        let upload: EntryFiles.Upload = { file, report in
            running += 1
            #expect(running == 1)
            report(0.5)
            await Task.yield()
            order.append(file.name)
            running -= 1
            if file.name == "bad.pdf" { throw APIError.server(status: 400, message: nil, fields: ["file": "No."]) }
            return Attachment(id: 10 + order.count, name: file.name)
        }
        for name in ["a.pdf", "bad.pdf", "b.pdf"] {
            files.add(name: name, isPDF: true, load: { try UploadFile(data: Self.pdf, name: name) }, upload: upload)
        }
        #expect(files.isSending && files.items.count == 4)
        await files.finish()
        #expect(!files.isSending && order == ["a.pdf", "bad.pdf", "b.pdf"])
        #expect(files.attachments.map(\.id) == [1, 11, 13])
        #expect(files.failures.map(\.reason) == ["No."])
        #expect(files.items.allSatisfy { !files.canRetry($0.id) })
    }

    /// A lost connection can be tried again; a removed file is gone even if it was waiting.
    @Test func retryAndRemove() async throws {
        let files = EntryFiles()
        let isOnline = Locked(false)
        let upload: EntryFiles.Upload = { file, _ in
            guard isOnline.value else { throw APIError.network }
            return Attachment(id: 5, name: file.name)
        }
        files.add(name: "a.pdf", load: { try UploadFile(data: Self.pdf, name: "a.pdf") }, upload: upload)
        files.add(name: "b.pdf", load: { try UploadFile(data: Self.pdf, name: "b.pdf") }, upload: upload)
        files.remove(files.items[1].id)
        await files.finish()
        let id = try #require(files.items.first?.id)
        #expect(files.items.count == 1 && files.canRetry(id))
        isOnline.update { $0 = true }
        files.retry(id, upload: upload)
        await files.finish()
        #expect(files.attachments.map(\.id) == [5])
    }

    /// A file of a kind nobody accepts fails with the server's words.
    @Test func unreadableFile() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
        try Data("hello".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        await #expect(throws: APIError.server(status: 400, message: nil, fields: ["file": "We only allow image and pdf files to be uploaded."])) {
            _ = try await FileIntake.read(url)
        }
    }

    /// The viewer needs a name with an ending and without folders.
    @Test func viewerNames() {
        #expect(FileViewer.fileName(for: Attachment(id: 1, name: "a/b.pdf", contentType: "application/pdf")) == "a-b.pdf")
        #expect(FileViewer.fileName(for: Attachment(id: 1, name: "scan", contentType: "application/pdf")) == "scan.pdf")
        #expect(FileViewer.fileName(for: Attachment(id: 1, name: "", contentType: "image/png")) == "file.png")
        #expect(!AttachmentLinks.areStale(loadedAt: Date()) && AttachmentLinks.areStale(loadedAt: Date(timeIntervalSinceNow: -241)))
    }
}
