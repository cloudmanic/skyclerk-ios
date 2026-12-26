//
// LedgerAmountTextTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// How typed amounts are read.
struct LedgerAmountTextTests {
    /// Both ways to write 1234.56 work everywhere; a single separator follows the region where it is unclear.
    @Test(arguments: [
        ("1,234.56", "en_US", "1234.56"), ("1.234,56", "en_US", "1234.56"), ("1,234.56", "de_DE", "1234.56"), ("1.234,56", "de_DE", "1234.56"),
        ("1,234", "en_US", "1234"), ("1,234", "de_DE", "1.23"), ("1.234", "de_DE", "1234"), ("12,5", "en_US", "12.5"), ("12.5", "de_DE", "12.5"),
        ("1,234,567", "en_US", "1234567"), ("1.234.567,8", "en_US", "1234567.8"), ("1,23,456.70", "en_IN", "123456.70"),
        ("1 234,56", "fr_FR", "1234.56"), ("1'234.56", "de_CH", "1234.56"), ("$79", "en_US", "79"), ("-14.75", "en_US", "14.75"),
        (".5", "en_US", "0.5"), ("7.", "en_US", "7"), ("0.005", "en_US", "0.01"), ("٧٫٥", "ar_EG", "7.5"),
    ])
    func reads(text: String, locale: String, expected: String) {
        #expect(AmountText.parse(text, locale: Locale(identifier: locale)) == Decimal(string: expected))
    }

    /// Anything else is not a number, rather than a wrong one.
    @Test(arguments: ["", " ", "abc", "1.2.3", "12abc", "1,2,3", ".", "1.23.45"])
    func refuses(text: String) {
        #expect(AmountText.parse(text, locale: Locale(identifier: "en_US")) == nil)
    }

    /// What the field is filled with can be read back.
    @Test func writes() {
        #expect(AmountText.string(from: -1234.5, locale: Locale(identifier: "en_US")) == "1234.50")
        #expect(AmountText.string(from: 1234.5, locale: Locale(identifier: "de_DE")) == "1234,50")
    }
}
