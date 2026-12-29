//
// ReceiptLookupTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Finding one receipt in a list that comes in pages.
@MainActor
struct ReceiptLookupTests {
    /// A server with receipts 9 and 8 on its first page, and 5 on its second and last.
    private func transport() -> StubTransport {
        StubTransport { request in
            let isFirst = request.url!.query()!.contains("page=1")
            let ids = isFirst ? [9, 8] : [5]
            let rows = ids.map { #"{"id":\#($0),"status":"Pending"}"# }.joined(separator: ",")
            return .init(body: "[\(rows)]", headers: ["X-Last-Page": isFirst ? "false" : "true"])
        }
    }

    /// Pages are turned only as far as needed.
    @Test(arguments: [(8, true, 1), (5, true, 2), (6, false, 2), (10, false, 1)])
    func find(id: Int, isThere: Bool, pages: Int) async throws {
        let transport = transport()
        let found = try await Make.app(transport).api.receipt(id: id)
        #expect((found?.id == id) == isThere)
        #expect(transport.requests.count == pages)
    }
}
