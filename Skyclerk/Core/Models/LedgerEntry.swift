//
// LedgerEntry.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// One income (positive) or expense (negative) in the ledger.
struct LedgerEntry: Decodable, Sendable, Equatable, Identifiable {
    var id: Int
    var date: Date
    var amount: Decimal
    var note: String
    var latitude: Double
    var longitude: Double
    var contact: Contact
    var category: Category
    var labels: [LedgerLabel]
    var files: [Attachment]
    /// The user who entered it. An update has to send it back or the server forgets it.
    var addedByID: Int

    var isExpense: Bool { amount < 0 }

    /// Where the entry was made, or nil when the phone had no location. The server stores "unknown" as 0.
    var coordinate: Coordinate? {
        longitude == 0 ? nil : Coordinate(latitude: latitude, longitude: longitude)
    }

    enum CodingKeys: String, CodingKey {
        case id, date, amount, note, contact, category, labels, files
        case latitude = "lat"
        case addedByID = "added_by_id"
        case longitude = "lon"
    }

    /// Creates an entry directly, for sample data and tests.
    init(id: Int, date: Date, amount: Decimal, note: String = "", latitude: Double = 0, longitude: Double = 0,
         contact: Contact, category: Category, labels: [LedgerLabel] = [], files: [Attachment] = [], addedByID: Int = 0) {
        self.id = id
        self.date = date
        self.amount = amount
        self.note = note
        self.latitude = latitude
        self.longitude = longitude
        self.contact = contact
        self.category = category
        self.labels = labels
        self.files = files
        self.addedByID = addedByID
    }

    /// Tolerates missing fields; the server sends null for empty labels and files.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        date = try values.value(.date, default: Date())
        amount = try values.value(.amount, default: 0)
        note = try values.value(.note, default: "")
        latitude = try values.value(.latitude, default: 0)
        longitude = try values.value(.longitude, default: 0)
        contact = try values.value(.contact, default: Contact(id: 0, name: ""))
        category = try values.value(.category, default: Category(id: 0, name: "", kind: amount < 0 ? .expense : .income))
        labels = try values.value(.labels, default: [])
        files = try values.value(.files, default: [])
        addedByID = try values.value(.addedByID, default: 0)
    }
}
