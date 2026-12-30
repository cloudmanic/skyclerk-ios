//
// DemoAccount.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// Someone with a login, or someone invited.
struct DemoPerson: Sendable {
    var id: Int
    var first: String
    var last: String
    var email: String
    var message = ""
}

/// A contact on the pretend server. Everything but the names is kept under the server's own keys.
struct DemoContact: Sendable {
    static let keys = ["address", "city", "state", "zip", "country", "phone", "fax", "website", "account_number", "email", "twitter",
                       "facebook", "linkedin"]

    var id: Int
    var name: String
    var first = ""
    var last = ""
    var fields: [String: String] = [:]

    var displayName: String { name.isEmpty ? "\(first) \(last)" : name }
}

/// A category on the pretend server.
struct DemoCategory: Sendable {
    var id: Int
    var name: String
    var isExpense: Bool
}

/// A label on the pretend server.
struct DemoLabel: Sendable {
    var id: Int
    var name: String
}

/// An uploaded file on the pretend server.
struct DemoFile: Sendable {
    var id: Int
    var name: String
    var type: String
    var size: Int
    var url: String
    var thumbnail: String
}

/// A ledger entry on the pretend server. Amounts are cents, so sums are exact.
struct DemoEntry: Sendable {
    var id: Int
    var date: String
    var cents: Int
    var note: String
    var latitude = 0.0
    var longitude = 0.0
    var contact: Int
    var category: Int
    var labels: [Int]
    var files: [Int]
    var addedBy = 1

    /// The day, which sorts and compares as text.
    var day: String { String(date.prefix(10)) }
}

/// A Snap!Clerk receipt on the pretend server.
struct DemoReceipt: Sendable {
    var id: Int
    var createdAt: String
    var status = "Pending"
    var contact = ""
    var category = ""
    var labels = ""
    var note = ""
    var cents = 0
    var latitude = ""
    var longitude = ""
    var file: Int
    var entry = 0
    var processedAt = DemoAccount.never
}

/// A line of the log on the pretend server.
struct DemoActivity: Sendable {
    var id = 0
    var createdAt: String
    var person = 1
    var action: String
    var change: String
    var name = ""
    var cents = 0
    var entry = 0
    var receipt = 0
}

/// One account on the pretend server, with everything in it.
struct DemoAccount: Sendable {
    /// Go's empty date.
    static let never = "0001-01-01T00:00:00Z"

    var id: Int
    var name: String
    var owner = 1
    var locale = "en-US"
    var currency = "USD"
    var isStarred = false
    var people = [DemoData.owner]
    var invites: [DemoPerson] = []
    var contacts: [DemoContact] = []
    var categories: [DemoCategory] = []
    var labels: [DemoLabel] = []
    var files: [DemoFile] = []
    var entries: [DemoEntry] = []
    var receipts: [DemoReceipt] = []
    var log: [DemoActivity] = []
    private var lastID: Int

    /// Creates an empty account with the usual categories.
    init(id: Int, name: String) {
        self.id = id
        self.name = name
        lastID = id * 1000
        addDefaultCategories()
    }

    /// An id nothing else in the account has.
    mutating func newID() -> Int {
        lastID += 1
        return lastID
    }

    /// The current time in the server's format.
    static func now() -> String { Date().formatted(.iso8601) }

    // MARK: Filling

    /// Puts the usual categories in.
    private mutating func addDefaultCategories() {
        for name in DemoData.categoryNames.income { categories.append(DemoCategory(id: newID(), name: name, isExpense: false)) }
        for name in DemoData.categoryNames.expense { categories.append(DemoCategory(id: newID(), name: name, isExpense: true)) }
    }

    /// Adds labels by name.
    mutating func addLabels(_ names: [String]) {
        for name in names { labels.append(DemoLabel(id: newID(), name: name)) }
    }

    /// Adds entries from lines of text; see DemoData for the format.
    mutating func addEntries(_ table: String) {
        for line in table.split(separator: "\n") {
            let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            let place = parts[7].split(separator: ",").compactMap { Double($0) }
            let lines = [parts[0], parts[5], "", "Total  " + parts[3].replacing("-", with: "")]
            let attached = parts[6].split(separator: ",").map { addSampleFile(name: String($0), title: parts[1], lines: lines) }
            let isExpense = parts[3].hasPrefix("-")
            entries.append(DemoEntry(
                id: newID(), date: "\(parts[0])T18:00:00Z", cents: Int(parts[3].replacing(".", with: ""))!, note: parts[5],
                latitude: place.first ?? 0, longitude: place.last ?? 0,
                contact: contacts.first { $0.displayName == parts[1] }!.id,
                category: categories.first { $0.name == parts[2] && $0.isExpense == isExpense }!.id,
                labels: parts[4].split(separator: ",").map { name in labels.first { $0.name == name }!.id }, files: attached))
        }
    }

    /// Draws a sample file and stores it.
    private mutating func addSampleFile(name: String, title: String, lines: [String]) -> Int {
        let data = DemoFiles.draw(name: name, title: title, lines: lines)
        return addFile(data, name: name, type: name.hasSuffix(".pdf") ? "application/pdf" : "image/jpeg",
                       thumbnail: DemoFiles.thumbnail(title: title, lines: lines))
    }

    /// Stores a file and returns its id.
    mutating func addFile(_ data: Data, name: String, type: String, thumbnail: Data) -> Int {
        let id = newID()
        files.append(DemoFile(id: id, name: name, type: type, size: data.count, url: DemoFiles.store(data, id: id, name: name).absoluteString,
                              thumbnail: DemoFiles.store(thumbnail, id: id, name: "small.jpeg").absoluteString))
        return id
    }

    /// Adds receipts in every state: three this month and two the month before.
    mutating func addReceipts() {
        let rows: [(day: String, title: String, status: String, day2: String, category: String, labels: String, note: String)] = [
            ("2026-11-10", "Office Depot", "Processed", "2026-11-11", "Office Supplies", "", "Printer paper"),
            ("2026-11-19", "Bluebird Coffee", "Processed", "2026-11-20", "Meals", "Travel, Tax Deductible", "Dinner at the trade show"),
            ("2026-12-09", "Blurry photo", "Rejected", "2026-12-10", "Meals", "", ""),
            ("2026-12-15", "Office Depot", "Processed", "2026-12-16", "Office Supplies", "", "Paper and ink"),
            ("2026-12-22", "Bluebird Coffee", "Pending", "", "Meals", "Client A", "Lunch with Olivia"),
        ]
        for row in rows {
            let entry = row.status == "Processed" ? entries.first { $0.day == row.day && $0.note == row.note } : nil
            let file = addSampleFile(name: "sc-mobile-\(row.day).jpeg", title: row.title, lines: [row.day, row.note])
            receipts.append(DemoReceipt(
                id: newID(), createdAt: "\(row.day)T19:30:00Z", status: row.status, contact: entry == nil ? "" : row.title,
                category: row.category, labels: row.labels, note: row.note, cents: entry?.cents ?? 0, file: file, entry: entry?.id ?? 0,
                processedAt: row.day2.isEmpty ? Self.never : "\(row.day2)T16:00:00Z"))
        }
    }

    /// Writes the log that the entries and receipts would have left behind.
    mutating func buildLog() {
        let partner = people.count > 1 ? 2 : 1
        for (index, entry) in entries.enumerated() {
            let person = index % 5 == 3 ? partner : 1
            entries[index].addedBy = person
            let receipt = receipts.first { $0.entry == entry.id }
            guard receipt == nil else { continue }
            log.append(activity(for: entry, change: "create", at: "\(entry.day)T16:\(10 + index % 45):00Z", person: person))
            // A few were corrected later.
            if index % 17 == 16, entry.day < "2026-12-20" {
                log.append(activity(for: entry, change: "update", at: "\(entry.day)T21:05:00Z", person: partner))
            }
        }
        for receipt in receipts {
            log.append(DemoActivity(createdAt: receipt.createdAt, action: "snapclerk", change: "create", receipt: receipt.id))
            if receipt.status != "Pending" {
                log.append(DemoActivity(createdAt: receipt.processedAt, action: "snapclerk", change: "update", entry: receipt.entry, receipt: receipt.id))
            }
        }
        if people.count > 1 {
            log.append(DemoActivity(createdAt: "2026-12-19T17:20:00Z", person: partner, action: "expense", change: "delete",
                                    name: "Office Depot", cents: -6318, entry: 999))
        }
        log.sort { $0.createdAt < $1.createdAt }
        for index in log.indices { log[index].id = index + 1 }
    }

    /// The log line for something done to an entry.
    private func activity(for entry: DemoEntry, change: String, at time: String, person: Int) -> DemoActivity {
        DemoActivity(createdAt: time, person: person, action: entry.cents < 0 ? "expense" : "income", change: change,
                     name: contacts.first { $0.id == entry.contact }?.displayName ?? "", cents: entry.cents, entry: entry.id)
    }

    /// Adds a line to the log for something the user just did.
    mutating func record(_ entry: DemoEntry, _ change: String) {
        var line = activity(for: entry, change: change, at: Self.now(), person: 1)
        line.id = (log.map(\.id).max() ?? 0) + 1
        log.append(line)
    }

    /// Adds a line to the log for a receipt the user just sent.
    mutating func record(_ receipt: DemoReceipt) {
        log.append(DemoActivity(id: (log.map(\.id).max() ?? 0) + 1, createdAt: receipt.createdAt, action: "snapclerk", change: "create", receipt: receipt.id))
    }

    /// Deletes what the server deletes when an account is cleared.
    mutating func clear() {
        invites = []
        contacts = []
        categories = []
        labels = []
        files = []
        entries = []
        receipts = []
        log = []
        addDefaultCategories()
    }

    // MARK: Reading

    /// The entries a ledger query asks for, newest first.
    func entries(matching query: [String: String]) -> [DemoEntry] {
        let search = query["search", default: ""].lowercased()
        let chosen = Set(query["label_ids", default: ""].split(separator: ",").compactMap { Int($0) })
        return entries.filter { entry in
            let contact = contacts.first { $0.id == entry.contact }
            let names = [contact?.name, contact?.first, contact?.last].compactMap { $0?.lowercased() }
            return Self.isKind(query["type"], cents: entry.cents)
                && (search.isEmpty || names.contains { $0.contains(search) })
                && (query["category_id"].flatMap(Int.init).map { $0 == entry.category } ?? true)
                && (chosen.isEmpty || !chosen.isDisjoint(with: entry.labels))
                && Self.isBetween(entry, query["start_date"], query["end_date"])
        }.sorted { ($0.date, $0.id) > ($1.date, $1.id) }
    }

    /// Whether an amount belongs to "income", "expense" or, when empty, either.
    private static func isKind(_ type: String?, cents: Int) -> Bool {
        type == "income" ? cents >= 0 : type == "expense" ? cents < 0 : true
    }

    /// Whether an entry lies in a range of the ledger's filter, which ends as the end day begins.
    static func isBetween(_ entry: DemoEntry, _ start: String?, _ end: String?) -> Bool {
        (start.map { entry.day >= $0 } ?? true) && (end.map { entry.day < $0 } ?? true)
    }

    /// The names an entry counts under in a report.
    func names(of entry: DemoEntry, in report: String) -> [String] {
        switch report {
        case "pnl-category": categories.filter { $0.id == entry.category }.map(\.name)
        case "pnl-label": labels.filter { entry.labels.contains($0.id) }.map(\.name)
        case "income-by-contact": entry.cents < 0 ? [] : contacts.filter { $0.id == entry.contact }.map(\.displayName)
        default: entry.cents < 0 ? contacts.filter { $0.id == entry.contact }.map(\.displayName) : []
        }
    }
}
#endif
