//
// ReportChartTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Testing
@testable import Skyclerk

/// The words under a report's chart.
@MainActor
struct ReportChartTests {
    /// The foot only mentions a number when bars were left out.
    @Test func foot() {
        #expect(ReportChart.foot(shown: 5, of: 5) == "Tap a bar to read it.")
        #expect(ReportChart.foot(shown: 16, of: 23) == "The 16 largest of 23. Tap a bar to read it.")
        #expect(ReportChart.barLimit == 16)
    }
}
