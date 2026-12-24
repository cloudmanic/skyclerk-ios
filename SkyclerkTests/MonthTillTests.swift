//
// MonthTillTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import CoreGraphics
import Testing
@testable import Skyclerk

/// Where the till's charts put their bars and points.
@MainActor
struct MonthTillTests {
    /// The tallest bar belongs to the largest income or expense, and the others are measured against it.
    @Test func barHeights() {
        let months = [PeriodTotals(period: "2026-11", income: 500, expense: -1000), PeriodTotals(period: "2026-12", income: 250, expense: 0)]
        let top = FlowBars.top(of: months)
        #expect(top == 1000)
        #expect(FlowBars.share(1000, of: top) == 1 && FlowBars.share(250, of: top) == 0.25)
        #expect(FlowBars.share(0, of: top) == 0 && FlowBars.share(5, of: 0) == 0)
    }

    /// Each point sits in the middle of its month's column, so the tap columns line up with them.
    @Test func trendPointsSitInTheirColumns() {
        let points = ProfitTrend.points([0, 50, 100, -100], in: CGSize(width: 400, height: 118))
        #expect(points.map(\.x) == [50, 150, 250, 350])
        #expect(points[2].y == 9 && points[3].y == 109)
        #expect(points[0].y == 59 && ProfitTrend.zero([0, 50, 100, -100], in: CGSize(width: 400, height: 118)) == 59)
    }

    /// Zero stays in the picture when every month gained, and a flat line does not divide by nothing.
    @Test func trendKeepsZeroInView() {
        let size = CGSize(width: 300, height: 118)
        #expect(ProfitTrend.zero([40, 80, 100], in: size) == 109)
        #expect(ProfitTrend.zero([-40, -80], in: size) == 9)
        #expect(ProfitTrend.points([0, 0], in: size).allSatisfy { $0.y.isFinite })
        #expect(ProfitTrend.points([], in: size).isEmpty)
    }

    /// The switch names its two charts.
    @Test func modes() {
        #expect(TillMode.allCases.map(\.title) == ["In and out", "Profit trend"])
    }
}
