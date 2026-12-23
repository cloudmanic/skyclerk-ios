//
// LedgerEntryRequest.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Body for creating a ledger entry. Separate from LedgerEntry because the server rewrites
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

    private enum Keys: String, CodingKey {
        case id, date, amount, note, lat, lon, contact, category, labels, files, name, email, type
        case accountID = "account_id"
        case firstName = "first_name"
        case lastName = "last_name"
    }

    /// Writes the keys by hand; they differ from the names the models decode.
    func encode(to encoder: Encoder) throws {
        var body = encoder.container(keyedBy: Keys.self)
        try body.encode(0, forKey: .id)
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
