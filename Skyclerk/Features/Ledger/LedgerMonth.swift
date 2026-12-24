//
// LedgerMonth.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The ledger's rows of one month.
struct LedgerMonth: Identifiable, Equatable {
    /// "2026-12", the same for the same month on every reload.
    var id: String
    var name: String
    var year: String
    var isCurrent: Bool
    var entries: [LedgerEntry]
    /// Income minus expenses, or nil while some of the month's rows are not loaded.
    var net: Decimal?

    /// Splits rows, which come newest first, into months. `isComplete` says whether every matching row is loaded;
    /// if not, more of the last month may follow, so it gets no sum.
    static func group(_ entries: [LedgerEntry], isComplete: Bool, now: Date = Date(), timeZone: TimeZone = .current) -> [LedgerMonth] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let names = calendar.standaloneMonthNames(in: Locale(identifier: "en_US"))
        let today = calendar.dateComponents([.year, .month], from: now)
        var months: [LedgerMonth] = []
        for entry in entries {
            let parts = calendar.dateComponents([.year, .month], from: entry.date)
            let id = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 1)
            if months.last?.id != id {
                months.append(LedgerMonth(id: id, name: names[(parts.month ?? 1) - 1], year: String(parts.year ?? 0),
                                          isCurrent: parts == today, entries: []))
            }
            months[months.count - 1].entries.append(entry)
        }
        for index in months.indices where isComplete || index < months.count - 1 {
            months[index].net = months[index].entries.reduce(0) { $0 + $1.amount }
        }
        return months
    }
}

private extension Calendar {
    /// Month names in a language, whatever the device is set to.
    func standaloneMonthNames(in locale: Locale) -> [String] {
        var copy = self
        copy.locale = locale
        return copy.standaloneMonthSymbols
    }
}

/// The words the ledger's screens put around an entry. English, like the rest of the app.
enum EntryWords {
    /// "Wed 23 · Consulting", the second line of a row that has no day column.
    static func meta(_ entry: LedgerEntry, timeZone: TimeZone = .current) -> String {
        let day = "\(format(entry.date, timeZone) { $0.weekday(.abbreviated) }) \(format(entry.date, timeZone) { $0.day() })"
        return entry.category.name.isEmpty ? day : "\(day) · \(entry.category.name)"
    }

    /// "earned on Tue, Dec 22", which follows the amount. Another year than this one is named.
    static func sentence(_ entry: LedgerEntry, now: Date = Date(), timeZone: TimeZone = .current) -> String {
        let isThisYear = format(entry.date, timeZone) { $0.year() } == format(now, timeZone) { $0.year() }
        let day = format(entry.date, timeZone) {
            let style = $0.weekday(.abbreviated).month(.abbreviated).day()
            return isThisYear ? style : style.year()
        }
        return entry.isExpense ? "spent on \(day)" : "earned on \(day)"
    }

    /// "Tue, Dec 22, 2026", the date with its year.
    static func day(_ date: Date, timeZone: TimeZone = .current) -> String {
        format(date, timeZone) { $0.weekday(.abbreviated).month(.abbreviated).day().year() }
    }

    /// "Dec 22, 2026 at 4:05 PM", for the history.
    static func moment(_ date: Date, timeZone: TimeZone = .current) -> String {
        let day = format(date, timeZone) { $0.month(.abbreviated).day().year() }
        return "\(day) at \(format(date, timeZone) { $0.hour().minute() })"
    }

    /// "1 entry", "1,204 entries".
    static func count(_ number: Int) -> String {
        "\(number.formatted(.number.locale(Locale(identifier: "en_US")))) \(number == 1 ? "entry" : "entries")"
    }

    /// Formats part of a date in English.
    private static func format(_ date: Date, _ timeZone: TimeZone, _ build: (Date.FormatStyle) -> Date.FormatStyle) -> String {
        date.formatted(build(Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: timeZone)))
    }
}
