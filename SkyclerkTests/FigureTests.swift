//
// FigureTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Testing
@testable import Skyclerk

/// How the big figure takes money apart to raise its cents.
@MainActor
struct FigureTests {
    /// The cents come off the end, wherever the currency puts its symbol and whichever mark it uses.
    @Test func split() {
        #expect(Figure.split("$2,176.12") == ("$2,176", ".12", ""))
        #expect(Figure.split("\u{2212}1.232.391,77 €") == ("\u{2212}1.232.391", ",77", " €"))
        #expect(Figure.split("$2,176") == ("$2,176", "", ""))
        #expect(Figure.split("$63") == ("$63", "", ""))
    }
}
