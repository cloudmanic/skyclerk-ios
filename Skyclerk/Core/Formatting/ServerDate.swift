//
// ServerDate.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Converts between Date and the date strings the API uses.
enum ServerDate {
    /// Reads RFC 3339 with any number of fraction digits.
    static func parse(_ text: String) -> Date? {
        var whole = text
        var fraction = 0.0
        if let dot = text.firstIndex(of: ".") {
            let digits = text[text.index(after: dot)...].prefix { $0.isASCII && $0.isNumber }
            fraction = Double("0.\(digits)") ?? 0
            whole = String(text[..<dot]) + String(text[digits.endIndex...])
        }
        guard let date = try? Date(whole, strategy: .iso8601) else { return nil }
        return date.addingTimeInterval(fraction)
    }

    /// Writes UTC with milliseconds, e.g. 2026-12-22T18:04:05.123Z.
    static func string(from date: Date) -> String {
        // Rounding first keeps 0.123 from being cut down to 0.122 by binary fractions.
        let milliseconds = (date.timeIntervalSince1970 * 1000).rounded()
        let seconds = (milliseconds / 1000).rounded(.down)
        let rest = Int(milliseconds - seconds * 1000)
        let base = Date(timeIntervalSince1970: seconds).formatted(.iso8601)
        return base.dropLast() + "." + String(format: "%03d", rest) + "Z"
    }

    /// Writes a calendar day, e.g. 2026-12-22, for the filters that take one.
    static func day(from date: Date, timeZone: TimeZone = .current) -> String {
        date.formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
    }
}
