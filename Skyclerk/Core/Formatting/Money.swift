//
// Money.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Amount formats. Always US dollars, whatever the account's currency, as in the hybrid.
enum Money {
    /// "$1,234.56" or "-$1,234.56", used in list rows.
    static func cents(_ amount: Decimal) -> String { format(amount, digits: 2) }

    /// "$1,234" or "-$1,234", used in the profit and loss bar.
    static func whole(_ amount: Decimal) -> String { format(amount, digits: 0) }

    /// The profit and loss total, where gains get a "+ " in front.
    static func profitAndLoss(_ amount: Decimal) -> String { (amount > 0 ? "+ " : "") + whole(amount) }

    /// The bare number, e.g. "-45.5" or "100", which is what the entry detail screen shows.
    static func plain(_ amount: Decimal) -> String { NSDecimalNumber(decimal: amount).stringValue }

    /// Reads a typed amount. The sign is dropped, since the screen decides between income and expense.
    static func parse(_ text: String, locale: Locale = .current) -> Decimal {
        var clean = text.trimmingCharacters(in: .whitespaces)
        if let group = locale.groupingSeparator, group != locale.decimalSeparator {
            clean = clean.replacingOccurrences(of: group, with: "")
        }
        if let point = locale.decimalSeparator, point != "." {
            clean = clean.replacingOccurrences(of: point, with: ".")
        }
        let isNumber = clean.wholeMatch(of: /[-+]?(\d+\.?\d*|\.\d+)/) != nil
        guard isNumber, let value = Decimal(string: clean, locale: Locale(identifier: "en_US_POSIX")) else { return 0 }
        return abs(value)
    }

    /// Formats with grouping and puts the sign before the dollar sign.
    private static func format(_ amount: Decimal, digits: Int) -> String {
        let number = abs(amount).formatted(.number.locale(Locale(identifier: "en_US")).grouping(.automatic)
            .precision(.fractionLength(digits)).rounded(rule: .toNearestOrAwayFromZero))
        return (amount < 0 ? "-$" : "$") + number
    }
}
