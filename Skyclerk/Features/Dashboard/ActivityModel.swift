//
// ActivityModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The lines of the log that happened on one day.
struct ActivityDay: Equatable, Sendable, Identifiable {
    /// Midnight at the start of the day.
    var day: Date
    /// Latest first.
    var items: [Activity]

    var id: Date { day }

    /// Splits the log, which comes latest first, into days in the phone's time zone.
    static func days(_ items: [Activity], calendar: Calendar = .current) -> [ActivityDay] {
        var days: [ActivityDay] = []
        for item in items {
            let day = calendar.startOfDay(for: item.createdAt)
            if days.last?.day == day {
                days[days.count - 1].items.append(item)
            } else {
                days.append(ActivityDay(day: day, items: [item]))
            }
        }
        return days
    }

    /// Whether the day is today, which gets the sun strip.
    func isToday(now: Date = Date(), calendar: Calendar = .current) -> Bool { calendar.isDate(day, inSameDayAs: now) }

    /// "Today", "Yesterday" or "Wednesday, December 23".
    func title(now: Date = Date(), calendar: Calendar = .current) -> String {
        if isToday(now: now, calendar: calendar) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(day, inSameDayAs: yesterday) {
            return "Yesterday"
        }
        var format = Date.FormatStyle(locale: Locale(identifier: "en_US")).weekday(.wide).month(.wide).day()
        format.timeZone = calendar.timeZone
        return day.formatted(format)
    }

    /// The year, for days that are not in this one.
    func detail(now: Date = Date(), calendar: Calendar = .current) -> String? {
        let year = calendar.component(.year, from: day)
        return year == calendar.component(.year, from: now) ? nil : String(year)
    }
}

/// The whole log of the account, a page at a time.
@MainActor
@Observable
final class ActivityModel {
    /// How many lines a page holds, as on the web.
    static let pageSize = 25

    private(set) var items: [Activity] = []
    /// How many lines the log has on all pages, or nil when the server does not say.
    private(set) var total: Int?
    private(set) var isLastPage = true
    /// False until the first answer arrives, so the screen can tell "empty" from "not loaded yet".
    private(set) var hasLoaded = false
    private(set) var isLoadingMore = false
    /// Why the log could not be loaded, or nil.
    private(set) var errorMessage: String?

    @ObservationIgnored private var page = 1
    /// The account the lines belong to, so another account's never show under this one's name.
    @ObservationIgnored private var accountID: Int?
    /// Counts reloads so an answer to an outdated question is dropped.
    @ObservationIgnored private var generation = 0

    /// Whether there is another page to fetch.
    var canLoadMore: Bool { !isLastPage && !items.isEmpty }

    /// "Viewing 1–25 of 131", once the server has said how many there are.
    var rangeText: String? {
        guard let total, !items.isEmpty else { return nil }
        return "Viewing 1–\(items.count) of \(max(total, items.count))"
    }

    /// Loads the first page again. A failure keeps the lines on screen when there are any.
    func reload(from app: AppModel) async {
        generation += 1
        let current = generation
        if accountID != app.session.accountID {
            accountID = app.session.accountID
            items = []
            total = nil
            hasLoaded = false
        }
        if !hasLoaded { errorMessage = nil }
        do {
            let first = try await app.api.activities(page: 1, limit: Self.pageSize)
            guard current == generation else { return }
            items = first.items
            total = first.total
            isLastPage = first.isLastPage
            page = 1
            hasLoaded = true
            errorMessage = nil
        } catch {
            guard current == generation, !hasLoaded, !(error is CancellationError) else { return }
            errorMessage = error.userMessage
        }
    }

    /// Appends the next page. Ignores taps while one is loading, and says so when it fails.
    func loadMore(from app: AppModel) async {
        guard canLoadMore, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let current = generation
        do {
            let next = try await app.api.activities(page: page + 1, limit: Self.pageSize)
            guard current == generation else { return }
            page += 1
            // Lines shift between pages when something happens meanwhile, so a page can repeat some.
            let known = Set(items.map(\.id))
            items += next.items.filter { !known.contains($0.id) }
            isLastPage = next.isLastPage
            total = next.total ?? total
        } catch {
            guard current == generation else { return }
            await app.overlays.message("Oops!", error.userMessage)
        }
    }
}
