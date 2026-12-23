//
// DateText.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The date formats the screens show. Always English and Gregorian, in the phone's time zone,
/// because the hybrid ignores the phone's region settings.
enum DateText {
    private static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    /// "Jan 05", the small first line of a row's date.
    static func monthDay(_ date: Date, timeZone: TimeZone = .current) -> String {
        let parts = components(date, timeZone)
        return "\(months[parts.month - 1]) \(pad(parts.day))"
    }

    /// "2026", the second line of a row's date.
    static func year(_ date: Date, timeZone: TimeZone = .current) -> String {
        String(components(date, timeZone).year)
    }

    /// "1/5/26", used on the entry detail screen.
    static func short(_ date: Date, timeZone: TimeZone = .current) -> String {
        let parts = components(date, timeZone)
        return "\(parts.month)/\(parts.day)/\(pad(parts.year % 100))"
    }

    /// "01/05/2026", used in the date field.
    static func field(_ date: Date, timeZone: TimeZone = .current) -> String {
        let parts = components(date, timeZone)
        return "\(pad(parts.month))/\(pad(parts.day))/\(parts.year)"
    }

    /// Splits a date into Gregorian parts.
    private static func components(_ date: Date, _ timeZone: TimeZone) -> (year: Int, month: Int, day: Int) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0, parts.month ?? 1, parts.day ?? 1)
    }

    /// Two digits with a leading zero.
    private static func pad(_ value: Int) -> String { value < 10 ? "0\(value)" : "\(value)" }
}
