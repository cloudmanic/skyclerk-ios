//
// EntryDraft.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// What the entry editor works on: a new entry, or the changes to a saved one.
@MainActor
@Observable
final class EntryDraft {
    let kind: EntryKind
    /// The saved entry being changed, or nil for a new one.
    let original: LedgerEntry?
    var contact: Contact?
    var category: Category?
    private(set) var date: Date
    var amountText: String
    var note: String
    var labels: [LedgerLabel]
    let files: EntryFiles
    var coordinate: Coordinate?

    /// How the form looked when it was opened, to tell whether leaving would lose something.
    @ObservationIgnored private var opened: Content?

    /// The parts a user can change, compared by id because names can change elsewhere.
    private struct Content: Equatable {
        var contact: Int?
        var category: Int?
        var date: Date
        var amount: String
        var note: String
        var labels: Set<Int>
        var files: [EntryFiles.Item.ID]
    }

    /// Starts an empty entry dated now.
    init(kind: EntryKind) {
        self.kind = kind
        original = nil
        date = Date()
        amountText = ""
        note = ""
        labels = []
        files = EntryFiles()
        opened = content
    }

    /// Starts from a saved entry. Its type stays, whatever is changed.
    init(editing entry: LedgerEntry, locale: Locale = .current) {
        kind = entry.isExpense ? .expense : .income
        original = entry
        contact = entry.contact
        category = entry.category
        date = entry.date
        amountText = AmountText.string(from: entry.amount, locale: locale)
        note = entry.note
        labels = entry.labels
        files = EntryFiles(saved: entry.files)
        coordinate = entry.coordinate
        opened = content
    }

    /// Whether leaving now would lose something. The position does not count, since the user did not enter it.
    var hasChanges: Bool { content != opened }

    private var content: Content {
        Content(contact: contact?.id, category: category?.id, date: date, amount: amountText, note: note,
                labels: Set(labels.map(\.id)), files: files.items.map(\.id))
    }

    /// Sets the calendar day. Choosing the day that is already set changes nothing, not even the time.
    func setDay(_ day: Date, calendar: Calendar = .current) {
        if !calendar.isDate(day, inSameDayAs: date) { date = day }
    }

    /// What is wrong with the amount before asking the server, or nil. An empty amount is left to the server's own message.
    func amountProblem(locale: Locale = .current) -> String? {
        let isBlank = amountText.trimmingCharacters(in: .whitespaces).isEmpty
        return isBlank || AmountText.parse(amountText, locale: locale) != nil ? nil : "Please enter an amount like \(AmountText.string(from: 12.5, locale: locale))."
    }

    /// Builds the request. Missing parts go out empty, which the server answers with a message for each field.
    func request(accountID: Int, now: Date = Date(), calendar: Calendar = .current, locale: Locale = .current) -> LedgerEntryRequest {
        let amount = AmountText.parse(amountText, locale: locale) ?? 0
        let time = original?.date ?? now
        return LedgerEntryRequest(
            accountID: accountID,
            date: date == original?.date ? date : Self.combine(day: date, time: time, calendar: calendar),
            amount: kind == .expense ? -amount : amount,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            coordinate: coordinate,
            contact: contact ?? Contact(id: 0, name: ""),
            category: category ?? Category(id: 0, name: "", kind: kind),
            labels: labels,
            files: files.attachments,
            id: original?.id ?? 0,
            addedByID: original?.addedByID ?? 0
        )
    }

    /// Puts a time of day on the chosen day, so the entry shows that day in the user's own time zone.
    static func combine(day: Date, time: Date, calendar: Calendar) -> Date {
        let clock = calendar.dateComponents([.hour, .minute, .second], from: time)
        return calendar.date(bySettingHour: clock.hour ?? 12, minute: clock.minute ?? 0, second: clock.second ?? 0, of: day) ?? day
    }
}
