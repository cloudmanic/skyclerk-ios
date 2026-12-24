//
// ReceiptStatus.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// How a receipt's status reads on screen.
extension Receipt {
    /// Whether this is the stand-in row for an upload that is still running.
    var isUploading: Bool { id < 0 }

    /// The word and ink of the status stamp.
    var stamp: (text: String, tone: PenWord.Tone) {
        switch state {
        case .pending: ("Pending", .blue)
        case .processed: ("Processed", .green)
        case .rejected: ("Rejected", .red)
        }
    }

    /// The first line of a row: the vendor once it is known, and until then what is going on.
    var title: String {
        if isUploading { return "Uploading…" }
        switch state {
        case .pending: return "Being read"
        case .processed: return contact.isEmpty ? "Receipt" : contact
        case .rejected: return "Could not be filed"
        }
    }

    /// The second line of a row, e.g. "Dec 15 · Office Supplies".
    func meta(now: Date = Date(), calendar: Calendar = .current) -> String {
        let day = Self.day(createdAt, now: now, calendar: calendar)
        return [state == .processed ? day : "Snapped \(day)", category].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    /// What the status means and what happens next, in one or two sentences.
    var explanation: String {
        switch state {
        case .pending: "We are reading this one. It goes into your ledger as soon as we are done."
        case .processed: "Filed in your ledger, with the receipt attached."
        case .rejected: "We could not read enough to file it. Lay it flat in good light and snap it again, or add the expense yourself."
        }
    }

    /// "today" for today, "Dec 15" this year and "Dec 15, 2025" for older days.
    private static func day(_ date: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "today" }
        var style = Date.FormatStyle(locale: Locale(identifier: "en_US"), calendar: calendar, timeZone: calendar.timeZone)
            .month(.abbreviated).day()
        if !calendar.isDate(date, equalTo: now, toGranularity: .year) { style = style.year() }
        return date.formatted(style)
    }
}
