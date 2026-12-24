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

    /// What VoiceOver calls the key.
    var title: String {
        switch self {
        case .thisMonth: "This month"
        case .lastMonth: "Last month"
        case .thisYear: "This year"
        case .lastYear: "Last year"
        }
    }

    /// What the key shows: the month or the year it stands for, such as "Dec" or "2026", which says more in less
    /// room than "This month".
    func label(today: Date = Date(), calendar: Calendar = .current) -> String {
        let start = range(today: today, calendar: calendar).start
        var format = Date.FormatStyle(locale: Locale(identifier: "en_US"))
        format.timeZone = calendar.timeZone
        let isMonth = self == .thisMonth || self == .lastMonth
        return start.formatted(isMonth ? format.month(.abbreviated) : format.year())
    }

    /// The days the key stands for. A period that is still running ends today.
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

/// The card that sets a report's days: a From and a To field over a row of four quick ranges.
/// A screen can put a field of its own above them, such as the choice of report.
struct ReportRangeCard<Top: View>: View {
    @Binding var range: ReportRange
    @ViewBuilder var top: Top

    @Environment(AppModel.self) private var app

    /// Creates the card with a field above the dates.
    init(range: Binding<ReportRange>, @ViewBuilder top: () -> Top) {
        _range = range
        self.top = top()
    }

    var body: some View {
        PaperCard {
            VStack(spacing: 14) {
                top
                // Side by side while both dates can be read whole, under each other on a narrow phone or with large text.
                ViewThatFits(in: .horizontal) {
                    EqualPair(spacing: 10) {
                        DayField(label: "From", date: range.start, action: pickStart)
                        DayField(label: "To", date: range.end, action: pickEnd)
                    }
                    VStack(spacing: 14) {
                        from
                        to
                    }
                }
                HStack(spacing: 8) {
                    ForEach(ReportPreset.allCases) { preset in
                        let isOn = preset.range() == range
                        Button(preset.label()) { range = preset.range() }
                            .buttonStyle(.pill(isOn ? .main : .plain, size: .small, fills: true))
                            .accessibilityLabel(preset.title)
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                            .accessibilityIdentifier("range-\(preset.rawValue)")
                    }
                }
            }
        }
    }

    /// The first day of the range as a field of the full width.
    private var from: some View { DateRow("From", date: range.start, action: pickStart) }

    /// The last day of the range as a field of the full width.
    private var to: some View { DateRow("To", date: range.end, action: pickEnd) }

    /// Asks for the first day.
    private func pickStart() {
        Task { if let day = await app.overlays.pickDate(range.start, title: "From") { range.setStart(day) } }
    }

    /// Asks for the last day.
    private func pickEnd() {
        Task { if let day = await app.overlays.pickDate(range.end, title: "To") { range.setEnd(day) } }
    }
}

/// A date field for half a row. It leaves the calendar mark out, which is what lets two dates with their years
/// stand side by side on a phone.
private struct DayField: View {
    var label: String
    var date: Date
    var action: () -> Void

    var body: some View {
        let text = date.formatted(.dateTime.month(.abbreviated).day().year())
        FieldRow(label) {
            Button(action: action) {
                Text(text)
                    .type(Typography.field)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .fieldBox()
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressDimStyle())
            .accessibilityLabel(label)
            .accessibilityValue(text)
            .accessibilityIdentifier(label)
        }
    }
}

extension ReportRangeCard where Top == EmptyView {
    /// Creates the card with only the dates.
    init(range: Binding<ReportRange>) {
        self.init(range: range) { EmptyView() }
    }
}

/// Two views side by side at the same width. Its ideal width is twice the wider one's, so `ViewThatFits` only
/// keeps it when neither view would be cut short; a plain row reports the sum, which hides a cut in the wider one.
struct EqualPair: Layout {
    var spacing: CGFloat = 10

    /// The width both get: the wider one's ideal width, or half of what is offered.
    private func width(_ proposal: ProposedViewSize, _ subviews: Subviews) -> CGFloat {
        let count = CGFloat(max(subviews.count, 1))
        if let offered = proposal.width, offered.isFinite { return max(0, (offered - spacing * (count - 1)) / count) }
        return subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
    }

    /// As wide as offered, or twice the wider view when nothing is offered; as tall as the taller view.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = width(proposal, subviews)
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: proposal.height)).height }.max() ?? 0
        let count = CGFloat(subviews.count)
        return CGSize(width: width * count + spacing * max(0, count - 1), height: height)
    }

    /// Puts the views next to each other, top aligned.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = width(ProposedViewSize(width: bounds.width, height: bounds.height), subviews)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + (width + spacing) * CGFloat(index), y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }
}
