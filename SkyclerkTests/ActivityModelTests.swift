//
// ActivityModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The log by day and by page.
@MainActor
struct ActivityModelTests {
    /// A server with three lines over two pages.
    private func server(fails: Locked<Bool> = Locked(false)) -> StubTransport {
        StubTransport { request in
            if fails.value { return .init(status: 500, body: #"{"error":"No log today."}"#) }
            let isSecond = (request.url!.query() ?? "").contains("page=2")
            let body = isSecond ? "[\(Sample.activityJSON(id: 2)),\(Sample.activityJSON(id: 1))]"
                : "[\(Sample.activityJSON(id: 3)),\(Sample.activityJSON(id: 2))]"
            return .init(body: body, headers: ["X-Last-Page": isSecond ? "true" : "false", "X-No-Limit-Count": "3"])
        }
    }

    /// Lines that happened on the same day share a card, latest day first, in the given time zone.
    @Test func groupsByDay() {
        let items = [Sample.activity(id: 4, at: "2026-12-23T16:00:00Z"), Sample.activity(id: 3, at: "2026-12-23T00:10:00Z"),
                     Sample.activity(id: 2, at: "2026-12-22T23:50:00Z"), Sample.activity(id: 1, at: "2025-12-31T12:00:00Z")]
        let days = ActivityDay.days(items, calendar: Sample.calendar)
        #expect(days.map { $0.items.map(\.id) } == [[4, 3], [2], [1]])
        #expect(days.map(\.day) == [Sample.date("2026-12-23"), Sample.date("2026-12-22"), Sample.date("2025-12-31")])
        #expect(ActivityDay.days([]).isEmpty)
    }

    /// A day is named the way people say it, with the year only when it is another one.
    @Test func dayTitles() {
        let now = Sample.date("2026-12-23T20:00:00Z")
        let days = ["2026-12-23", "2026-12-22", "2026-12-16", "2025-12-31"].map { ActivityDay(day: Sample.date($0), items: []) }
        #expect(days.map { $0.title(now: now, calendar: Sample.calendar) } == ["Today", "Yesterday", "Wednesday, December 16", "Wednesday, December 31"])
        #expect(days.map { $0.detail(now: now, calendar: Sample.calendar) } == [nil, nil, nil, "2025"])
        #expect(days.map { $0.isToday(now: now, calendar: Sample.calendar) } == [true, false, false, false])
    }

    /// Pages follow each other without repeating a line, and the screen says how far it is.
    @Test func paging() async {
        let transport = server()
        let app = Make.app(transport)
        let model = ActivityModel()
        #expect(!model.hasLoaded && model.rangeText == nil && !model.canLoadMore)
        await model.reload(from: app)
        #expect(model.items.map(\.id) == [3, 2] && model.canLoadMore && model.rangeText == "Viewing 1–2 of 3")
        #expect(transport.requests.last?.url?.query() == "page=1&limit=25")
        await model.loadMore(from: app)
        #expect(model.items.map(\.id) == [3, 2, 1] && !model.canLoadMore && model.rangeText == "Viewing 1–3 of 3")
        await model.reload(from: app)
        #expect(model.items.map(\.id) == [3, 2] && model.canLoadMore)
    }

    /// A first load that fails says why; a later one that fails keeps the lines.
    @Test func failures() async {
        let fails = Locked(true)
        let app = Make.app(server(fails: fails))
        let model = ActivityModel()
        await model.reload(from: app)
        #expect(!model.hasLoaded && model.errorMessage == "No log today.")
        fails.value = false
        await model.reload(from: app)
        #expect(model.hasLoaded && model.errorMessage == nil)
        fails.value = true
        await model.reload(from: app)
        #expect(model.items.count == 2 && model.errorMessage == nil)
    }
}
