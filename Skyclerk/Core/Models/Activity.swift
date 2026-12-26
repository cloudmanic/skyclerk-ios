//
// Activity.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// One line of the account's log: who did what to an entry or a receipt.
struct Activity: Decodable, Sendable, Equatable, Identifiable {
    /// What the line is about. Raw values are the server's.
    enum Subject: String, Sendable {
        case income
        case expense
        case receipt = "snapclerk"
        case contact
        case other
    }

    /// What happened to it. Raw values are the server's. A receipt is updated when it is processed or rejected.
    enum Change: String, Sendable {
        case created = "create"
        case updated = "update"
        case deleted = "delete"
        case other
    }

    var id: Int
    var createdAt: Date
    var subject: Subject
    var change: Change
    /// The contact's name when it happened. Empty for receipts.
    var name: String
    /// Signed; 0 for receipts.
    var amount: Decimal
    /// The first name of who did it.
    var userName: String
    /// The server's sentence, such as "Jane created an income ledger entry of 85.00 from Acme Design."
    var message: String
    /// The entry it is about, even if that is gone. See `opensEntry`.
    var ledgerID: Int?
    var receiptID: Int?
    /// Whether the entry still exists, so its screen can be opened.
    var opensEntry: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, amount, message, user, ledger, action
        case createdAt = "created_at"
        case change = "sub_action"
        case ledgerID = "ledger_id"
        case receiptID = "snapclerk_id"
    }

    /// The keys read from the user and entry inside.
    private enum NestedKeys: String, CodingKey {
        case id
        case firstName = "first_name"
    }

    /// Tolerates missing optional fields. The server sends 0 for "no entry" and an entry with id 0 for a deleted one.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        createdAt = try values.value(.createdAt, default: Date())
        subject = Subject(rawValue: try values.value(.action, default: "")) ?? .other
        change = Change(rawValue: try values.value(.change, default: "")) ?? .other
        name = try values.value(.name, default: "")
        amount = try values.cents(.amount)
        message = try values.value(.message, default: "")
        let entry = try values.value(.ledgerID, default: 0)
        ledgerID = entry == 0 ? nil : entry
        let receipt = try values.value(.receiptID, default: 0)
        receiptID = receipt == 0 ? nil : receipt
        let user = try? values.nestedContainer(keyedBy: NestedKeys.self, forKey: .user)
        userName = try user?.value(.firstName, default: "") ?? ""
        let ledger = try? values.nestedContainer(keyedBy: NestedKeys.self, forKey: .ledger)
        opensEntry = try ledger?.value(.id, default: 0) ?? 0 != 0
    }
}
