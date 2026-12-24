//
// FormattingTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Money and dates as the hybrid prints them.
struct FormattingTests {
    private let us = Locale(identifier: "en_US")

    /// List rows and the profit and loss bar.
    @Test func money() {
        #expect(Money.cents(Decimal(string: "1234.5")!) == "$1,234.50")
        #expect(Money.cents(Decimal(string: "-0.07")!) == "-$0.07")
        #expect(Money.cents(1_234_567) == "$1,234,567.00")
        #expect(Money.profitAndLoss(2450) == "+ $2,450")
        #expect(Money.profitAndLoss(Decimal(string: "-1234.5")!) == "-$1,235")
        #expect(Money.profitAndLoss(0) == "$0")
        #expect(Money.plain(Decimal(string: "-45.50")!) == "-45.5")
    }

    /// The account's currency and number format, with a true minus sign.
    @Test func accountMoney() {
        let amount = Decimal(string: "-1234.5")!
        let us = Account(id: 1, ownerID: 1, name: "")
        let german = Account(id: 1, ownerID: 1, name: "", locale: "de-DE", currency: "EUR")
        let japanese = Account(id: 1, ownerID: 1, name: "", locale: "ja-JP", currency: "JPY")
        #expect(Money.text(amount, in: us) == "\u{2212}$1,234.50")
        #expect(Money.text(amount, in: nil) == "\u{2212}$1,234.50")
        #expect(Money.text(-amount, in: us) == "$1,234.50")
        #expect(Money.text(-amount, in: us, sign: .both) == "+$1,234.50")
        #expect(Money.text(amount, in: us, sign: .none) == "$1,234.50")
        #expect(Money.text(amount, in: us, cents: false) == "\u{2212}$1,235")
        #expect(Money.text(amount, in: german) == "\u{2212}1.234,50\u{A0}€")
        #expect(Money.text(1200, in: japanese).filter(\.isNumber) == "1200")
        #expect(Money.text(0, in: us, sign: .both) == "$0.00")
        #expect(Money.text(Decimal(string: "-0.004")!, in: us) == "$0.00")
        #expect(Money.symbol(in: us) == "$" && Money.symbol(in: german) == "€")
    }

    /// A day in the calendar of the phone, not in UTC.
    @Test func serverDay() {
        let date = Date(timeIntervalSince1970: 1_772_683_200) // 2026-03-05 04:00 UTC
        #expect(ServerDate.day(from: date, timeZone: TimeZone(identifier: "UTC")!) == "2026-03-05")
        #expect(ServerDate.day(from: date, timeZone: TimeZone(identifier: "America/Los_Angeles")!) == "2026-03-04")
    }

    /// Typed amounts, including other countries' decimal keys and nonsense.
    @Test func parsing() {
        #expect(Money.parse("12.34", locale: us) == Decimal(string: "12.34"))
        #expect(Money.parse(" 1,234.5 ", locale: us) == Decimal(string: "1234.5"))
        #expect(Money.parse("-5", locale: us) == 5)
        #expect(Money.parse(".5", locale: us) == Decimal(string: "0.5"))
        #expect(Money.parse("1.234,5", locale: Locale(identifier: "de_DE")) == Decimal(string: "1234.5"))
        #expect(Money.parse("", locale: us) == 0)
        #expect(Money.parse("1.2.3", locale: us) == 0)
    }

    /// Go writes any number of fraction digits.
    @Test(arguments: ["2026-03-05T20:30:00Z", "2026-03-05T12:30:00-08:00", "2026-03-05T20:30:00.000000000Z"])
    func serverDates(text: String) {
        #expect(ServerDate.parse(text) == Date(timeIntervalSince1970: 1_772_742_600))
    }

    /// Fractions are kept, garbage is refused.
    @Test func serverDateEdges() throws {
        let date = try #require(ServerDate.parse("2026-03-05T12:30:00.25-08:00"))
        #expect(date.timeIntervalSince1970 == 1_772_742_600.25)
        #expect(ServerDate.parse("yesterday") == nil)
        #expect(ServerDate.string(from: date) == "2026-03-05T20:30:00.250Z")
    }

    /// The screen formats, in the phone's time zone.
    @Test func dateText() {
        let date = Date(timeIntervalSince1970: 1_772_683_200) // 2026-03-05 04:00 UTC
        let utc = TimeZone(identifier: "UTC")!
        #expect(DateText.monthDay(date, timeZone: utc) == "Mar 05")
        #expect(DateText.year(date, timeZone: utc) == "2026")
        #expect(DateText.short(date, timeZone: utc) == "3/5/26")
        #expect(DateText.field(date, timeZone: TimeZone(identifier: "America/Los_Angeles")!) == "03/04/2026")
    }
}
