//
// LedgerEntryRequest.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Body for creating or updating a ledger entry. Separate from LedgerEntry because the server rewrites
/// the contact and category it is given, so only known-good values may be sent.
struct LedgerEntryRequest: Encodable, Sendable, Equatable {
    var accountID: Int
    var date: Date
    var amount: Decimal
    var note: String
    var coordinate: Coordinate?
    var contact: Contact
    var category: Category
    var labels: [LedgerLabel]
    var files: [Attachment]
    /// 0 creates an entry. An update has to carry the entry's id, or the server creates a second one.
    var id = 0
    /// The user who entered it. The server fills it in for a new entry but overwrites it on an update.
    var addedByID = 0

    private enum Keys: String, CodingKey {
        case id, date, amount, note, lat, lon, contact, category, labels, files, name, email, type
        case accountID = "account_id"
        case addedByID = "added_by_id"
        case firstName = "first_name"
        case lastName = "last_name"
    }

    /// Writes the keys by hand; they differ from the names the models decode.
    func encode(to encoder: Encoder) throws {
        var body = encoder.container(keyedBy: Keys.self)
        try body.encode(id, forKey: .id)
        if addedByID != 0 { try body.encode(addedByID, forKey: .addedByID) }
        try body.encode(accountID, forKey: .accountID)
        try body.encode(date, forKey: .date)
        try body.encode(amount, forKey: .amount)
        try body.encode(note, forKey: .note)
        try body.encode(coordinate?.latitude ?? 0, forKey: .lat)
        try body.encode(coordinate?.longitude ?? 0, forKey: .lon)

        // The server overwrites all four name fields of an existing contact, so none may be left out.
        var person = body.nestedContainer(keyedBy: Keys.self, forKey: .contact)
        try person.encode(contact.id, forKey: .id)
        try person.encode(accountID, forKey: .accountID)
        try person.encode(contact.name, forKey: .name)
        try person.encode(contact.firstName, forKey: .firstName)
        try person.encode(contact.lastName, forKey: .lastName)
        try person.encode(contact.email, forKey: .email)

        var group = body.nestedContainer(keyedBy: Keys.self, forKey: .category)
        try group.encode(category.id, forKey: .id)
        try group.encode(accountID, forKey: .accountID)
        try group.encode(category.name, forKey: .name)
        try group.encode(category.kind.serverType, forKey: .type)

        var tags = body.nestedUnkeyedContainer(forKey: .labels)
        for label in labels {
            var tag = tags.nestedContainer(keyedBy: Keys.self)
            try tag.encode(label.id, forKey: .id)
            try tag.encode(accountID, forKey: .accountID)
            try tag.encode(label.name, forKey: .name)
        }

        var attachments = body.nestedUnkeyedContainer(forKey: .files)
        for file in files {
            var attachment = attachments.nestedContainer(keyedBy: Keys.self)
            try attachment.encode(file.id, forKey: .id)
        }
    }
}

extension LedgerEntryRequest {
    /// Starts from a saved entry with nothing changed. The server replaces every field, so change only what the user
    /// changed. An expense keeps its negative amount.
    init(editing entry: LedgerEntry, accountID: Int) {
        self.init(accountID: accountID, date: entry.date, amount: entry.amount, note: entry.note, coordinate: entry.coordinate,
                  contact: entry.contact, category: entry.category, labels: entry.labels, files: entry.files,
                  id: entry.id, addedByID: entry.addedByID)
    }
}
