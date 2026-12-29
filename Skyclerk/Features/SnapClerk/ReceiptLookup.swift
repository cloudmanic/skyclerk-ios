//
// ReceiptLookup.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension SkyclerkAPI {
    /// Finds one receipt with file links that still work, which expire after a few minutes. The server can only list
    /// receipts, newest first, so this turns pages until it is past the id. Nil means there is no such receipt.
    func receipt(id: Int) async throws -> Receipt? {
        var page = 1
        while true {
            let next = try await receipts(page: page)
            if let match = next.items.first(where: { $0.id == id }) { return match }
            guard !next.isLastPage, let oldest = next.items.last, oldest.id > id else { return nil }
            page += 1
        }
    }
}
