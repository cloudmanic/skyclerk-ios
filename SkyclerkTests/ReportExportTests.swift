//
// ReportExportTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Reports as files.
struct ReportExportTests {
    /// Only values that would break a row are quoted, and quotes inside are doubled.
    @Test func fields() {
        #expect(CSV.field("Rent") == "Rent")
        #expect(CSV.field("Hart, Olivia") == "\"Hart, Olivia\"")
        #expect(CSV.field("The \"Big\" Job") == "\"The \"\"Big\"\" Job\"")
        #expect(CSV.field("Two\nlines") == "\"Two\nlines\"")
        #expect(CSV.field("Two\r\nlines") == "\"Two\r\nlines\"")
    }

    /// Amounts are bare numbers with a point, whatever the phone's region.
    @Test func amounts() {
        #expect(CSV.amount(1234567.5) == "1234567.50")
        #expect(CSV.amount(-45) == "-45.00")
        #expect(CSV.amount(Decimal(string: "0.005")!) == "0.01")
    }

    /// Rows end the way spreadsheets expect.
    @Test func text() {
        #expect(CSV.text([["Category", "Amount"], ["Meals, out", "-12.00"]]) == "Category,Amount\r\n\"Meals, out\",-12.00\r\n")
    }

    /// The file keeps its name and starts with the mark that tells Excel it is UTF-8.
    @Test func writesTheFile() throws {
        let file = ReportFile(name: "skyclerk-income-by-contact.csv", text: "Contact,Amount\r\nCafé,5.00\r\n")
        let url = try file.write()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        #expect(url.lastPathComponent == "skyclerk-income-by-contact.csv")
        let data = try Data(contentsOf: url)
        #expect(Array(data.prefix(3)) == [0xEF, 0xBB, 0xBF])
        #expect(String(decoding: data.dropFirst(3), as: UTF8.self) == file.text)
    }
}
