//
// Money.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Amount formats.
enum Money {
    /// Which signs an amount shows.
    enum Sign: Sendable {
        /// A minus for negative amounts.
        case minus
        /// A minus for negative and a plus for positive amounts.
        case both
        /// None, where a label or color says it.
        case none
    }

    /// An amount in the account's currency and number format, such as "+$1,234.56" or "−1.234,56 €", with a true minus sign.
    /// Without an account it is US dollars. `cents: false` rounds to whole units, for charts and tight places.
    static func text(_ amount: Decimal, in account: Account?, sign: Sign = .minus, cents: Bool = true) -> String {
        var style = Decimal.FormatStyle.Currency(code: account?.currency ?? "USD", locale: locale(of: account))
            .rounded(rule: .toNearestOrAwayFromZero)
        if !cents { style = style.precision(.fractionLength(0)) }
        let number = abs(amount).formatted(style)
        // An amount that is rounded to zero has no sign.
        guard sign != .none, number != Decimal(0).formatted(style) else { return number }
        if amount < 0 { return "\u{2212}" + number }
        return (sign == .both ? "+" : "") + number
    }

    /// The account's currency symbol, such as "$", for amount fields.
    static func symbol(in account: Account?) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale(of: account)
        formatter.numberStyle = .currency
        formatter.currencyCode = account?.currency ?? "USD"
        return formatter.currencySymbol
    }

    /// The account's locale, which the user picks together with the currency.
    private static func locale(of account: Account?) -> Locale { Locale(identifier: account?.locale ?? "en-US") }

    /// "$1,234.56" or "-$1,234.56", always in US dollars. Use `text` to follow the account.
    static func cents(_ amount: Decimal) -> String { format(amount, digits: 2) }

    /// "$1,234" or "-$1,234", always in US dollars.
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
