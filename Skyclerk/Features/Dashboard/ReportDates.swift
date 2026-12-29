//
// ReportDates.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A range of days that is one tap away, so most reports need no calendar.
enum ReportPreset: String, CaseIterable, Identifiable, Sendable {
    case thisMonth
    case lastMonth
    case thisYear
    case lastYear

    var id: String { rawValue }

    /// What VoiceOver calls the word.
    var title: String {
        switch self {
        case .thisMonth: "This month"
        case .lastMonth: "Last month"
        case .thisYear: "This year"
        case .lastYear: "Last year"
        }
    }

    /// What the row shows: the month or the year it stands for, such as "Dec" or "2026", which says more in less
    /// room than "This month".
    func label(today: Date = Date(), calendar: Calendar = .current) -> String {
        let start = range(today: today, calendar: calendar).start
        var format = Date.FormatStyle(locale: Locale(identifier: "en_US"))
        format.timeZone = calendar.timeZone
        let isMonth = self == .thisMonth || self == .lastMonth
        return start.formatted(isMonth ? format.month(.abbreviated) : format.year())
    }

    /// The days the word stands for. A period that is still running ends today.
    func range(today: Date = Date(), calendar: Calendar = .current) -> ReportRange {
        let day = calendar.startOfDay(for: today)
        let unit: Calendar.Component = self == .thisMonth || self == .lastMonth ? .month : .year
        guard let current = calendar.dateInterval(of: unit, for: day) else { return ReportRange(start: day, end: day) }
        guard self == .lastMonth || self == .lastYear else { return ReportRange(start: current.start, end: day) }
        let start = calendar.date(byAdding: unit, value: -1, to: current.start) ?? current.start
        return ReportRange(start: start, end: calendar.date(byAdding: .day, value: -1, to: current.start) ?? current.start)
    }
}

extension ReportRange {
    /// Moves the first day. A start after the end takes the end along, so the range is never backwards.
    mutating func setStart(_ day: Date, calendar: Calendar = .current) {
        start = calendar.startOfDay(for: day)
        if end < start { end = start }
    }

    /// Moves the last day. An end before the start takes the start along.
    mutating func setEnd(_ day: Date, calendar: Calendar = .current) {
        end = calendar.startOfDay(for: day)
        if end < start { start = end }
    }

    /// "Jan 1, 2026 – Dec 24, 2026", for the head of a report.
    func text(calendar: Calendar = .current, locale: Locale = Locale(identifier: "en_US")) -> String {
        var format = Date.FormatStyle(locale: locale).month(.abbreviated).day().year()
        format.timeZone = calendar.timeZone
        return "\(start.formatted(format)) – \(end.formatted(format))"
    }
}

/// The quick ranges as a row of words, the one in use circled in pen. No word is circled while the days are of the
/// reader's own choosing. It picks its colours from the surface, so it can stand in a hero.
struct ReportPresetRow: View {
    @Binding var range: ReportRange

    @Environment(\.surface) private var surface

    var body: some View {
        // The hero beside the page is narrow on an open Duo, where the wide row would cut off the years.
        ViewThatFits(in: .horizontal) {
            words(inset: 15)
            words(inset: 9)
        }
        .motion(Motion.quick, value: range)
    }

    /// The row of words, with this much room on both sides of each.
    private func words(inset: CGFloat) -> some View {
        HStack(spacing: 2) {
            ForEach(ReportPreset.allCases) { preset in
                let isOn = preset.range() == range
                Button {
                    range = preset.range()
                    Haptics.select()
                } label: {
                    Text(preset.label())
                        .type(Typography.bodyStrong)
                        .foregroundStyle(surface.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, inset)
                        .frame(minHeight: 32)
                        .looped(isOn)
                        .frame(minHeight: Metrics.minTap)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())
                .accessibilityLabel(preset.title)
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("range-\(preset.rawValue)")
            }
        }
        // The first word starts at the text edge, not its padding.
        .padding(.leading, -inset)
    }
}

/// The first and the last day of a report as two lines of a form. Put it in a `RuledStack`.
struct ReportDayRows: View {
    @Binding var range: ReportRange

    @Environment(AppModel.self) private var app

    var body: some View {
        DateRow("From", date: range.start, action: pickStart)
        DateRow("To", date: range.end, action: pickEnd)
    }

    /// Asks for the first day.
    private func pickStart() {
        Task { if let day = await app.overlays.pickDate(range.start, title: "From") { range.setStart(day) } }
    }

    /// Asks for the last day.
    private func pickEnd() {
        Task { if let day = await app.overlays.pickDate(range.end, title: "To") { range.setEnd(day) } }
    }
}

extension View {
    /// Draws the firm rule that closes a column of figures above its total, over the thin one of the row before.
    func firmRuleAbove() -> some View {
        overlay(alignment: .top) {
            Theme.rule2.frame(height: Metrics.Border.rule2).offset(y: -Metrics.Border.rule).accessibilityHidden(true)
        }
    }
}
