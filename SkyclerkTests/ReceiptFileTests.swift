//
// ReceiptFileTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
import UIKit
@testable import Skyclerk

/// Reading what the user chose.
struct ReceiptFileTests {
    /// Any picture becomes a JPEG, because the server refuses some kinds.
    @Test func pictures() async throws {
        let png = try #require(UIGraphicsImageRenderer(size: CGSize(width: 20, height: 10)).image { _ in }.pngData())
        let file = try await ReceiptFile.read(png, name: "scan.png")
        #expect(file.contentType == "image/jpeg" && file.data.starts(with: [0xFF, 0xD8, 0xFF]))
    }

    /// A PDF keeps its bytes and its name.
    @Test func pdf() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "receipt-\(UUID().uuidString).pdf")
        try Data("%PDF-1.4 test".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let file = try await ReceiptFile.read(url)
        #expect(file.isPDF && file.name == url.lastPathComponent && file.data == Data("%PDF-1.4 test".utf8))
    }

    /// Anything else is refused with a reason, and so is a file that is gone.
    @Test func refusals() async {
        await #expect { try await ReceiptFile.read(Data("hello".utf8), name: "notes.txt") } throws: {
            $0.userMessage == "We only allow image and pdf files to be uploaded."
        }
        await #expect { try await ReceiptFile.read(URL(filePath: "/nowhere/receipt.pdf")) } throws: {
            $0.userMessage == "We could not read that file. Please try another one."
        }
    }
}
