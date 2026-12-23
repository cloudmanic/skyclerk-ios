//
// EntryDraft.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The entry being added. Shared because the Labels screen edits it too.
@MainActor
@Observable
final class EntryDraft {
    let kind: EntryKind
    var contactText = ""
    var categoryText = ""
    var date = Date()
    var amountText = ""
    var note = ""
    var labels: [LedgerLabel] = []
    var files: [Attachment] = []
    var coordinate: Coordinate?

    /// The last picks. They only count while the text still matches, so typing over a pick replaces it.
    private var pickedContact: Contact?
    private var pickedCategory: Category?

    /// Starts an empty entry dated now.
    init(kind: EntryKind) { self.kind = kind }

    /// Takes a contact from the picker.
    func pick(_ contact: Contact) {
        pickedContact = contact
        contactText = contact.displayName
    }

    /// Takes a category from the picker.
    func pick(_ category: Category) {
        pickedCategory = category
        categoryText = category.name
    }

    /// The picked contact, or a new one named after the typed text.
    var contact: Contact {
        if let pickedContact, pickedContact.displayName == contactText { return pickedContact }
        return Contact(id: 0, name: contactText)
    }

    /// The picked category, or a new one named after the typed text.
    var category: Category {
        if let pickedCategory, pickedCategory.name == categoryText { return pickedCategory }
        return Category(id: 0, name: categoryText, kind: kind)
    }

    /// Sets the calendar day. The time of day is added when saving.
    func setDay(_ day: Date) { date = day }

    /// Builds the request. An empty amount becomes 0, which the server answers with its own message.
    func request(accountID: Int, now: Date = Date(), calendar: Calendar = .current, locale: Locale = .current) -> LedgerEntryRequest {
        let amount = Money.parse(amountText, locale: locale)
        return LedgerEntryRequest(
            accountID: accountID,
            date: Self.combine(day: date, time: now, calendar: calendar),
            amount: kind == .expense ? -amount : amount,
            note: note,
            coordinate: coordinate,
            contact: contact,
            category: category,
            labels: labels,
            files: files
        )
    }

    /// Puts the current time on the chosen day, so the entry shows that day in the user's own time zone.
    static func combine(day: Date, time: Date, calendar: Calendar) -> Date {
        let clock = calendar.dateComponents([.hour, .minute, .second], from: time)
        return calendar.date(bySettingHour: clock.hour ?? 12, minute: clock.minute ?? 0, second: clock.second ?? 0, of: day) ?? day
    }
}
