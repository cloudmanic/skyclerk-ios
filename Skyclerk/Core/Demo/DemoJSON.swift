//
// DemoJSON.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// The pretend server's data in the real server's JSON.
extension DemoAccount {
    /// Cents as an amount that is written without binary rounding.
    static func amount(_ cents: Int) -> NSDecimalNumber { NSDecimalNumber(decimal: Decimal(cents) / 100) }

    var json: [String: Any] { ["id": id, "owner_id": owner, "name": name, "locale": locale, "currency": currency, "starred": isStarred] }

    /// A person as a user.
    static func json(user person: DemoPerson) -> [String: Any] {
        ["id": person.id, "first_name": person.first, "last_name": person.last, "email": person.email, "status": "Active",
         "last_activity": "2026-12-22T17:45:00Z", "accounts": NSNull()]
    }

    /// A person as an open invite.
    static func json(invite person: DemoPerson) -> [String: Any] {
        ["id": person.id, "first_name": person.first, "last_name": person.last, "email": person.email, "message": person.message,
         "created_at": "2026-12-21T18:00:00Z", "expires_at": "2026-12-28T18:00:00Z"]
    }

    /// A contact in full.
    func json(contact: DemoContact) -> [String: Any] {
        var json: [String: Any] = ["id": contact.id, "account_id": id, "name": contact.name, "first_name": contact.first,
                                   "last_name": contact.last, "avatar_url": ""]
        for key in DemoContact.keys { json[key] = contact.fields[key] ?? "" }
        return json
    }

    /// A category. Inside an entry the type is a number, elsewhere a word.
    func json(category: DemoCategory, inEntry: Bool = false) -> [String: Any] {
        let same = Set(categories.filter { $0.name == category.name }.map(\.id))
        let type = inEntry ? (category.isExpense ? "1" : "2") : (category.isExpense ? "expense" : "income")
        return ["id": category.id, "account_id": id, "name": category.name, "type": type,
                "count": inEntry ? 0 : entries.count { same.contains($0.category) }]
    }

    /// A label.
    func json(label: DemoLabel, inEntry: Bool = false) -> [String: Any] {
        ["id": label.id, "account_id": id, "name": label.name, "count": inEntry ? 0 : entries.count { $0.labels.contains(label.id) }]
    }

    /// A file by its id.
    func json(file id: Int) -> [String: Any] {
        guard let file = files.first(where: { $0.id == id }) else { return ["id": 0, "url": "", "thumb_600_by_600_url": ""] }
        return ["id": file.id, "account_id": self.id, "name": file.name, "type": file.type, "size": file.size, "url": file.url,
                "thumb_600_by_600_url": file.thumbnail]
    }

    /// An entry in full.
    func json(entry: DemoEntry) -> [String: Any] {
        ["id": entry.id, "account_id": id, "date": entry.date, "amount": Self.amount(entry.cents), "note": entry.note,
         "lat": entry.latitude, "lon": entry.longitude, "added_by_id": entry.addedBy, "contact_id": entry.contact, "category_id": entry.category,
         "contact": contacts.first { $0.id == entry.contact }.map { json(contact: $0) } ?? [:],
         "category": categories.first { $0.id == entry.category }.map { json(category: $0, inEntry: true) } ?? [:],
         "labels": labels.filter { entry.labels.contains($0.id) }.map { json(label: $0, inEntry: true) },
         "files": entry.files.map { json(file: $0) }]
    }

    /// A receipt in full.
    func json(receipt: DemoReceipt) -> [String: Any] {
        ["id": receipt.id, "account_id": id, "created_at": receipt.createdAt, "added_by_id": 1, "status": receipt.status,
         "file_id": receipt.file, "file": json(file: receipt.file), "ledger_id": receipt.entry, "amount": Self.amount(receipt.cents),
         "contact": receipt.contact, "category": receipt.category, "labels": receipt.labels, "note": receipt.note,
         "lat": receipt.latitude, "lon": receipt.longitude, "processed_at": receipt.processedAt]
    }

    /// A line of the log, with the server's sentence.
    func json(activity: DemoActivity) -> [String: Any] {
        let person = people.first { $0.id == activity.person } ?? DemoData.owner
        let entry = entries.first { $0.id == activity.entry }
        return ["id": activity.id, "account_id": id, "created_at": activity.createdAt, "user_id": person.id, "user": Self.json(user: person),
                "action": activity.action, "sub_action": activity.change, "name": activity.name, "amount": Self.amount(activity.cents),
                "ledger_id": activity.entry, "ledger": entry.map { json(entry: $0) } ?? ["id": 0], "contact_id": 0, "label_id": 0,
                "category_id": 0, "snapclerk_id": activity.receipt, "message": message(activity, by: person.first, entry: entry)]
    }

    /// The server's sentence for a line of the log.
    private func message(_ activity: DemoActivity, by name: String, entry: DemoEntry?) -> String {
        if activity.receipt > 0 {
            if activity.change == "create" { return "\(name) uploaded a new receipt to be reviewed." }
            guard activity.entry > 0 else { return "\(name)'s uploaded receipt was rejected." }
            let contact = contacts.first { $0.id == entry?.contact }?.displayName ?? ""
            return "\(name)'s uploaded receipt has been processed for \(contact)."
        }
        let amount = String(format: "%.2f", Double(activity.cents) / 100)
        let word = activity.change == "create" ? "from" : "for"
        return "\(name) \(activity.change)d an \(activity.action) ledger entry of \(amount) \(word) \(activity.name)."
    }

    // MARK: Sums

    /// Income, expenses and profit of some entries.
    static func totals(_ entries: [DemoEntry]) -> [String: Any] {
        let income = entries.map(\.cents).filter { $0 > 0 }.reduce(0, +)
        let expense = entries.map(\.cents).filter { $0 < 0 }.reduce(0, +)
        return ["income": amount(income), "expense": amount(expense), "profit": amount(income + expense)]
    }

    /// The filter lists for a type of entry.
    func summary(type: String?) -> [String: Any] {
        let rows = entries(matching: ["type": type ?? ""])
        let years = Dictionary(grouping: rows) { Int($0.day.prefix(4)) ?? 0 }
        return [
            "years": years.keys.sorted(by: >).map { ["year": $0, "count": years[$0]!.count] },
            "labels": labels.sorted { $0.name < $1.name }.map { label in
                ["id": label.id, "name": label.name, "count": rows.count { $0.labels.contains(label.id) }] as [String: Any]
            }.filter { $0["count"] as? Int != 0 },
            "categories": categories.sorted { $0.name < $1.name }.map { category in
                ["id": category.id, "name": category.name, "count": rows.count { $0.category == category.id }] as [String: Any]
            }.filter { $0["count"] as? Int != 0 },
        ]
    }

    /// The entries a report covers, those of its last day included.
    func entries(from start: String?, through end: String?) -> [DemoEntry] {
        entries.filter { entry in (start.map { entry.day >= $0 } ?? true) && (end.map { entry.day <= $0 } ?? true) }
    }

    /// A report by its path. Periods and names without entries are left out, as on the server.
    func report(_ name: String, query: [String: String]) -> [[String: Any]] {
        let rows = entries(from: query["start"], through: query["end"])
        var groups: [String: [DemoEntry]] = [:]
        for entry in rows {
            let keys = name == "pnl" ? [Self.period(of: entry, by: query["group"])] : names(of: entry, in: name)
            for key in keys { groups[key, default: []].append(entry) }
        }
        let keys = query["sort"] == "desc" ? groups.keys.sorted(by: >) : groups.keys.sorted()
        return keys.map { key in
            if name == "pnl" { return Self.totals(groups[key]!).merging(["date": key]) { first, _ in first } }
            return ["name": key, "amount": Self.amount(groups[key]!.map(\.cents).reduce(0, +))]
        }
    }

    /// The month, quarter or year of an entry, as the server writes it.
    private static func period(of entry: DemoEntry, by group: String?) -> String {
        let year = entry.day.prefix(4)
        switch group {
        case "year": return String(year)
        case "quarter": return "\(year)-Q\((Int(entry.day.dropFirst(5).prefix(2))! + 2) / 3)"
        default: return String(entry.day.prefix(7))
        }
    }
}
#endif
