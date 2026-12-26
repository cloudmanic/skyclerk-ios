//
// ReceiptStatusTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// How a receipt's status reads.
struct ReceiptStatusTests {
    /// A receipt with a status.
    private func receipt(_ status: String, id: Int = 1, contact: String = "", category: String = "") -> Receipt {
        Receipt(id: id, createdAt: Date(timeIntervalSince1970: 1_797_336_000), status: status, contact: contact, category: category)
    }

    /// Every status has its stamp, and one the app does not know counts as pending.
    @Test(arguments: [("Pending", "Pending", PenWord.Tone.blue), ("Processed", "Processed", .green), ("Rejected", "Rejected", .red), ("Odd", "Pending", .blue)])
    func stamps(status: String, text: String, tone: PenWord.Tone) {
        let stamp = receipt(status).stamp
        #expect(stamp.text == text && stamp.tone == tone)
    }

    /// The vendor is only a title once somebody has read it off the receipt.
    @Test func titles() {
        #expect(receipt("Pending").title == "Being read")
        #expect(receipt("Rejected").title == "Could not be filed")
        #expect(receipt("Processed", contact: "Office Depot").title == "Office Depot")
        #expect(receipt("Processed").title == "Receipt")
        #expect(receipt("Pending", id: -1, contact: "Uploading...").title == "Uploading…")
    }

    /// The day is short while it is close, and the year shows only on older receipts.
    @Test func meta() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let sent = Date(timeIntervalSince1970: 1_797_336_000)
        let nextDay = sent.addingTimeInterval(86_400), nextYear = sent.addingTimeInterval(86_400 * 60)
        #expect(receipt("Pending", category: "Meals").meta(now: sent, calendar: calendar) == "Snapped today · Meals")
        #expect(receipt("Processed", category: "Meals").meta(now: nextDay, calendar: calendar) == "Dec 15 · Meals")
        #expect(receipt("Rejected").meta(now: nextYear, calendar: calendar) == "Snapped Dec 15, 2026")
    }
}
