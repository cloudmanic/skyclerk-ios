//
// AmountText.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Reads and writes the amount in the entry editor.
enum AmountText {
    /// Reads a typed or pasted amount in either style, "1,234.56" or "1.234,56", without its sign. Nil when it is not a number.
    /// Where one separator could mean both, as in "1.234", the user's own region decides.
    static func parse(_ text: String, locale: Locale = .current) -> Decimal? {
        // Spaces and apostrophes only ever group digits.
        var clean = text.filter { !$0.isWhitespace && !"'’".contains($0) && $0.unicodeScalars.first?.properties.generalCategory != .currencySymbol }
        if let sign = clean.first, "+-\u{2212}".contains(sign) { clean.removeFirst() }
        // Keyboards of some regions type their own digits.
        clean = String(clean.map { $0.wholeNumberValue.map { Character(String($0)) } ?? ($0 == "٫" ? "." : $0 == "٬" ? "," : $0) })
        guard clean.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == "." || $0 == ",") }), clean.contains(where: \.isNumber) else { return nil }

        let point = decimalPoint(in: clean, locale: locale)
        let parts = point.map { clean.split(separator: $0, omittingEmptySubsequences: false).map(String.init) } ?? [clean]
        guard parts.count <= 2, let whole = ungrouped(parts[0]), parts.count == 1 || parts[1].allSatisfy(\.isNumber) else { return nil }
        guard let value = Decimal(string: "\(whole.isEmpty ? "0" : whole).\(parts.count == 2 ? parts[1] : "")0", locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        // The books keep two decimals.
        var exact = value
        var rounded = Decimal()
        NSDecimalRound(&rounded, &exact, 2, .plain)
        return rounded
    }

    /// Writes a saved amount for the field: no sign, no grouping, the region's decimal separator.
    static func string(from amount: Decimal, locale: Locale = .current) -> String {
        abs(amount).formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(2)))
    }

    /// Decides which separator, if any, starts the decimals.
    private static func decimalPoint(in text: String, locale: Locale) -> Character? {
        guard let last = text.lastIndex(where: { $0 == "." || $0 == "," }) else { return nil }
        let mark = text[last]
        let other: Character = mark == "." ? "," : "."
        if text.contains(other) { return mark }
        if text.count(where: { $0 == mark }) > 1 { return nil }
        if locale.decimalSeparator == String(mark) { return mark }
        // "1,234" is a thousand and more where the comma groups, but "12,5" can only be decimals.
        let hasGroup = last > text.startIndex && text.distance(from: last, to: text.endIndex) == 4
        return hasGroup ? nil : mark
    }

    /// Takes the grouping out of the whole part, or gives nil when the groups make no sense.
    private static func ungrouped(_ text: String) -> String? {
        if text.allSatisfy(\.isNumber) { return text }
        guard text.wholeMatch(of: /\d{1,3}([.,]\d{2,3})*[.,]\d{3}/) != nil, !(text.contains(".") && text.contains(",")) else { return nil }
        return text.filter(\.isNumber)
    }
}
