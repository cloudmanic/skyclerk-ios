//
// ActivityRow.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One line of the log as a row shows it: who it is about, what happened, and where a tap leads.
struct ActivityLine: Equatable, Sendable {
    /// Where a tap on the row leads.
    enum Target: Equatable, Sendable {
        case entry(Int)
        case snapClerk
    }

    /// What stands at the front of the row.
    enum Front: Equatable, Sendable {
        case contact(String)
        case receipt(isRejected: Bool)
        case icon(String)
    }

    var title: String
    /// Whether the title is the server's whole sentence, which needs a second line.
    var titleIsSentence = false
    /// What was done and by whom, such as "Added by Jane".
    var detail: String
    var stamp: String
    var stampTone: PenWord.Tone
    /// The entry's amount, or nil when the line is not about money.
    var amount: Decimal?
    /// Whether the entry is gone, which strikes its amount out.
    var isDeleted = false
    var front: Front
    var target: Target?

    /// Reads a line of the log. Entries are shown by contact and amount; anything the app does not know by the
    /// server's own sentence.
    init(_ activity: Activity) {
        let by = activity.userName.isEmpty ? "" : " by \(activity.userName)"
        switch activity.subject {
        case .income, .expense:
            (stamp, stampTone) = activity.subject == .income ? ("Income", .green) : ("Expense", .red)
            isDeleted = activity.change == .deleted
            target = activity.opensEntry ? activity.ledgerID.map(Target.entry) : nil
            let verb = switch activity.change {
            case .created: "Added"
            case .updated: "Changed"
            case .deleted: "Deleted"
            case .other: "Changed"
            }
            detail = verb + by
            if activity.name.isEmpty {
                title = activity.message
                titleIsSentence = true
                front = .icon(activity.subject == .income ? "plus" : "minus")
            } else {
                title = activity.name
                amount = activity.amount
                front = .contact(activity.name)
            }
        case .receipt:
            (stamp, stampTone) = ("Snap!Clerk", .blue)
            target = .snapClerk
            let isRejected = activity.change == .updated && activity.ledgerID == nil
            front = .receipt(isRejected: isRejected)
            title = activity.change == .created ? "Receipt sent in" : isRejected ? "Receipt could not be read" : "Receipt turned into an entry"
            // The title says what happened; only the sending in has someone behind it worth naming.
            detail = activity.change == .created && !activity.userName.isEmpty ? "By \(activity.userName)" : ""
        case .contact, .other:
            (stamp, stampTone) = activity.subject == .contact ? ("Contacts", .blue) : ("Other", .blue)
            title = activity.message.isEmpty ? "Something changed" : activity.message
            titleIsSentence = true
            detail = activity.userName.isEmpty ? "" : "By \(activity.userName)"
            front = .icon(activity.subject == .contact ? "person.crop.square" : "clock")
            target = activity.opensEntry ? activity.ledgerID.map(Target.entry) : nil
        }
    }

    /// When a line happened. In a list grouped by day that is the time, such as "4:12 PM". With `day: true`, for a
    /// short list of the latest lines, only today's keep the time; older ones say "Yesterday" or "Dec 23".
    static func time(_ date: Date, day: Bool, now: Date = Date(), calendar: Calendar = .current, locale: Locale = .current) -> String {
        if day, !calendar.isDate(date, inSameDayAs: now) { return self.day(date, now: now, calendar: calendar) }
        var format = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)
        format.timeZone = calendar.timeZone
        return date.formatted(format)
    }

    /// "Today", "Yesterday", or the date as "Dec 23", with the year when it is not this one.
    static func day(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let start = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: now)
        if start == today { return "Today" }
        if start == calendar.date(byAdding: .day, value: -1, to: today) { return "Yesterday" }
        let text = DateText.monthDay(date, timeZone: calendar.timeZone).replacingOccurrences(of: " 0", with: " ")
        let year = DateText.year(date, timeZone: calendar.timeZone)
        return year == DateText.year(now, timeZone: calendar.timeZone) ? text : "\(text), \(year)"
    }
}

/// A line of the log in a list. Put it in a `RowGroup`. A row that leads somewhere is a button.
struct ActivityRow: View {
    var activity: Activity
    /// Whether the time leads with the day, for a list that is not grouped by day.
    var showsDay = false

    @Environment(AppModel.self) private var app

    var body: some View {
        let line = ActivityLine(activity)
        Group {
            if let target = line.target {
                Button { open(target) } label: { content(line) }.buttonStyle(RowButtonStyle())
            } else {
                content(line)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(line.stamp). \(activity.message)")
        .accessibilityValue(ActivityLine.time(activity.createdAt, day: showsDay))
        .accessibilityIdentifier("activity-\(activity.id)")
    }

    /// The row itself: the front, what happened and when, and at the end the amount over the stamp, which keeps
    /// every stamp of a list in one column.
    private func content(_ line: ActivityLine) -> some View {
        HStack(spacing: 11) {
            front(line.front)
            VStack(alignment: .leading, spacing: 3) {
                Text(line.title).type(Typography.bodyStrong).foregroundStyle(Theme.ink)
                    .lineLimit(line.titleIsSentence ? 3 : 2)
                    .multilineTextAlignment(.leading)
                when(line)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 5) {
                if let amount = line.amount { amountText(amount, isDeleted: line.isDeleted) }
                PenWord(line.stamp, line.stampTone)
            }
            .fixedSize()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(minHeight: 58)
        .contentShape(Rectangle())
    }

    /// What was done, by whom and when, as the quiet second line.
    private func when(_ line: ActivityLine) -> some View {
        let time = ActivityLine.time(activity.createdAt, day: showsDay)
        return Text(line.detail.isEmpty ? time : "\(line.detail) · \(time)")
            .type(Typography.meta)
            .foregroundStyle(Theme.ink2)
            .lineLimit(2)
            .multilineTextAlignment(.leading)
    }

    /// The amount as in the ledger, or struck out when the entry is gone.
    @ViewBuilder private func amountText(_ amount: Decimal, isDeleted: Bool) -> some View {
        if isDeleted {
            MoneyText(amount, tone: .inherit).foregroundStyle(Theme.ink2).strikethrough()
        } else {
            MoneyText(amount)
        }
    }

    /// The picture at the front of the row.
    @ViewBuilder private func front(_ front: ActivityLine.Front) -> some View {
        switch front {
        case let .contact(name): Avatar(name: name)
        case let .receipt(isRejected): ReceiptThumb(isRejected ? .unreadable : .plain).frame(width: 38)
        case let .icon(name): RowIcon(name)
        }
    }

    /// Goes where the row points. An entry opens on top of the screen the row is on, so Back returns to it.
    private func open(_ target: ActivityLine.Target) {
        switch target {
        case let .entry(id): app.router.push(.entry(id: id))
        case .snapClerk: app.router.open(.snapClerk)
        }
    }
}
