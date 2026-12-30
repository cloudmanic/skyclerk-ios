//
// DemoServer.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// The pretend server's memory and rules. Changes last until the app quits.
struct DemoServer: Sendable {
    /// A status with a body and the paging headers.
    struct Answer: Sendable {
        var status = 200
        var body = Data()
        var headers: [String: String] = [:]

        /// Any JSON.
        init(_ json: Any, status: Int = 200) {
            self.status = status
            // Slashes stay as they are, so links look the same as from the server.
            body = (try? JSONSerialization.data(withJSONObject: json, options: [.withoutEscapingSlashes])) ?? Data()
        }

        /// One page of a list.
        init(_ rows: [[String: Any]], page: Int, limit: Int) {
            let start = min((page - 1) * limit, rows.count)
            let end = min(start + limit, rows.count)
            self.init(Array(rows[start..<end]))
            headers = ["X-Last-Page": end == rows.count ? "true" : "false", "X-Offset": String((page - 1) * limit), "X-Limit": String(limit),
                       "X-No-Limit-Count": String(rows.count)]
        }

        /// A PDF.
        init(pdf: Data) {
            body = pdf
            headers = ["Content-Type": "application/pdf"]
        }

        /// Success without a body.
        static let done: Answer = {
            var answer = Answer([:], status: 204)
            answer.body = Data()
            return answer
        }()

        /// A single error text.
        static func refuse(_ text: String) -> Answer { Answer(["error": text], status: 400) }

        /// Errors by field.
        static func refuse(fields: [String: String]) -> Answer { Answer(["errors": fields], status: 400) }

        static let missing = Answer(["error": "No record found."], status: 404)
    }

    /// A request taken apart.
    struct Call {
        var method: String
        /// The path behind the account id, or the whole path of a call without one.
        var path: [String]
        var query: [String: String]
        var json: [String: Any]
        var form: DemoForm?

        var page: Int { max(1, query["page"].flatMap(Int.init) ?? 1) }
        /// The id at the end of the path.
        var id: Int { path.last.flatMap(Int.init) ?? 0 }

        /// A text from the JSON body, without spaces around it.
        func text(_ key: String) -> String { (json[key] as? String ?? "").trimmingCharacters(in: .whitespaces) }
    }

    private var user = DemoData.owner
    private var accounts = DemoData.accounts()

    /// Answers a request.
    mutating func answer(_ request: URLRequest) -> Answer {
        let url = request.url!
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let parts = url.path().split(separator: "/").map(String.init)
        var call = Call(method: request.httpMethod ?? "GET", path: parts,
                        query: Dictionary(items.map { ($0.name, $0.value ?? "") }) { $1 },
                        json: request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any] ?? [:],
                        form: DemoForm(request))
        guard parts.count > 3, parts[0] == "api", let id = Int(parts[2]) else { return publicAnswer(call) }
        guard let index = accounts.firstIndex(where: { $0.id == id }) else { return .missing }
        call.path = Array(parts.dropFirst(3))
        switch call.path[0] {
        case "ping": return Answer(["status": Self.pingStatus])
        case "me": return updateMe(call)
        case "account": return account(call, at: index)
        case "users", "user-invite": return people(call, at: index)
        case "ledger", "ledger-summary", "ledger-pl-summary": return Self.ledger(call, in: &accounts[index])
        case "contacts": return Self.contacts(call, in: &accounts[index])
        case "categories": return Self.categories(call, in: &accounts[index])
        case "labels": return Self.labels(call, in: &accounts[index])
        case "files": return Self.files(call, in: &accounts[index])
        case "snapclerk": return Self.receipts(call, in: &accounts[index])
        case "activities": return Self.activities(call, in: accounts[index])
        case "reports": return Self.report(call, in: accounts[index])
        default: return .missing
        }
    }

    // MARK: Sign-in and support

    /// Calls outside an account.
    private func publicAnswer(_ call: Call) -> Answer {
        switch call.path.joined(separator: "/") {
        case "oauth/token":
            if call.text("password").contains("wrong") { return .refuse("Sorry, we could not find your account.") }
            return Answer(["access_token": "demo", "user_id": user.id, "token_type": "bearer"] as [String: Any])
        case "register": return Answer(["access_token": "demo", "user_id": user.id, "account_id": accounts.first?.id ?? 0] as [String: Any])
        case "registration-config": return Answer(["site_key": "1x00000000000000000000AA"])
        case "forgot-password":
            return call.text("email").contains("wrong") ? .refuse("Sorry, we could not find your account.") : .done
        case "oauth/me":
            return Answer(DemoAccount.json(user: user).merging(["accounts": accounts.map(\.json)]) { $1 })
        default: return .done
        }
    }

    /// Changes the signed-in user's name and email, or accepts a new password.
    private mutating func updateMe(_ call: Call) -> Answer {
        if call.path.last == "change-password" {
            return call.text("current").contains("wrong") ? .refuse("Current password was not correct.") : .done
        }
        user.first = call.text("first_name")
        user.last = call.text("last_name")
        user.email = call.text("email")
        for index in accounts.indices {
            if let row = accounts[index].people.firstIndex(where: { $0.id == user.id }) { accounts[index].people[row] = user }
        }
        return Answer(DemoAccount.json(user: user))
    }

    // MARK: Account

    /// The subscription's status and processor; the launch options can ask for another one than a trial.
    private static let subscription = (LaunchOptions.demoBilling ?? "Trial/None").components(separatedBy: "/")

    /// Follows the subscription the way the server does.
    private static var pingStatus: String {
        ["Expired", "Delinquent"].contains(subscription[0]) ? subscription[0].lowercased() : "ok"
    }

    /// The account itself, its subscription, and creating, clearing and deleting it.
    private mutating func account(_ call: Call, at index: Int) -> Answer {
        switch (call.method, call.path.dropFirst().first) {
        case ("PUT", nil):
            accounts[index].name = call.text("name")
            accounts[index].locale = call.text("locale")
            accounts[index].currency = call.text("currency")
            accounts[index].owner = call.json["owner_id"] as? Int ?? 0
            return Answer(accounts[index].json)
        case (_, nil): return Answer(accounts[index].json)
        case (_, "new"):
            accounts.append(DemoAccount(id: (accounts.map(\.id).max() ?? 0) + 1, name: call.text("name")))
            return Answer(accounts[accounts.count - 1].json)
        case ("PUT", "star"):
            guard let isStarred = call.json["starred"] as? Bool else { return .refuse(fields: ["starred": "The starred field must be true or false."]) }
            accounts[index].isStarred = isStarred
            return Answer(accounts[index].json)
        case (_, "clear"):
            accounts[index].clear()
            return .done
        case (_, "delete"):
            accounts.remove(at: index)
            return Answer(accounts.map(\.json))
        case (_, "billing"): return Answer(Self.billing)
        case (_, "billing-history"): return Answer(Self.billingHistory)
        default: return .done
        }
    }

    /// The subscription. Only one paid through Stripe has a card.
    private static var billing: [String: Any] {
        let isStripe = subscription.last == "Stripe"
        return ["id": 1, "payment_processor": subscription.last ?? "", "subscription": "Monthly", "status": subscription[0],
                "trial_expire": "2027-01-05T00:00:00Z", "card_brand": isStripe ? "Visa" : "", "card_last_4": isStripe ? "4242" : "",
                "current_period_start": "2026-12-05T00:00:00Z", "current_period_end": "2027-01-05T00:00:00Z"]
    }

    /// The trial, and three payments once it is over.
    private static var billingHistory: [[String: Any]] {
        let trial: [String: Any] = ["date": "2026-09-05T00:00:00Z", "amount": 0, "transaction": "Free Trial", "payment_method": "", "invoice_url": ""]
        guard subscription[0] != "Trial" else { return [trial] }
        return ["2026-12", "2026-11", "2026-10"].map {
            ["date": "\($0)-05T00:00:00Z", "amount": 6, "transaction": "Payment", "payment_method": "Visa 4242", "invoice_url": ""]
        } + [trial]
    }

    /// Users and invites.
    private mutating func people(_ call: Call, at index: Int) -> Answer {
        switch (call.method, call.path[0], call.path.last) {
        case ("GET", _, "invite"): return Answer(accounts[index].invites.map(DemoAccount.json(invite:)))
        case ("GET", _, _): return Answer(accounts[index].people.map(DemoAccount.json(user:)))
        case ("POST", _, _):
            var errors: [String: String] = [:]
            if call.text("first_name").isEmpty { errors["first_name"] = "The first name field is required." }
            if call.text("last_name").isEmpty { errors["last_name"] = "The last name field is required." }
            if !call.text("email").contains("@") { errors["email"] = "The email field must be a valid email address." }
            guard errors.isEmpty else { return .refuse(fields: errors) }
            accounts[index].invites.append(DemoPerson(id: accounts[index].newID(), first: call.text("first_name"), last: call.text("last_name"),
                                                      email: call.text("email"), message: call.text("message")))
        case (_, "user-invite", _): accounts[index].invites.removeAll { $0.id == call.id }
        default: accounts[index].people.removeAll { $0.id == call.id }
        }
        return .done
    }

    // MARK: Ledger

    /// Entries, their totals and the filter lists.
    private static func ledger(_ call: Call, in account: inout DemoAccount) -> Answer {
        switch (call.method, call.path[0], call.path.count) {
        case (_, "ledger-pl-summary", _): return Answer(DemoAccount.totals(account.entries(matching: call.query)))
        case (_, "ledger-summary", _): return Answer(account.summary(type: call.query["type"]))
        case ("GET", _, 1):
            return Answer(account.entries(matching: call.query).map { account.json(entry: $0) }, page: call.page, limit: 25)
        case ("POST", _, 1): return save(call, in: &account, replacing: nil)
        default: break
        }
        guard let index = account.entries.firstIndex(where: { $0.id == call.id }) else { return .missing }
        switch call.method {
        case "PUT": return save(call, in: &account, replacing: index)
        case "DELETE":
            let entry = account.entries.remove(at: index)
            account.record(entry, "delete")
            return .done
        default: return Answer(account.json(entry: account.entries[index]))
        }
    }

    /// Checks an entry the way the server does and stores it. Unknown contacts, categories and labels are created.
    private static func save(_ call: Call, in account: inout DemoAccount, replacing index: Int?) -> Answer {
        let cents = Int((((call.json["amount"] as? NSNumber)?.doubleValue ?? 0) * 100).rounded())
        let contact = call.json["contact"] as? [String: Any] ?? [:]
        let names = ["name", "first_name", "last_name"].map { contact[$0] as? String ?? "" }
        let category = call.json["category"] as? [String: Any] ?? [:]
        let categoryName = category["name"] as? String ?? ""
        var errors: [String: String] = [:]
        if cents == 0 { errors["amount"] = "The amount field is required." }
        if categoryName.isEmpty { errors["category"] = "Category name is required." }
        if names[0].isEmpty, names[1].isEmpty || names[2].isEmpty {
            errors["contact"] = "A company name or contact first and last name is required."
        }
        guard errors.isEmpty else { return .refuse(fields: errors) }

        let contactID = account.contacts.first {
            $0.id == contact["id"] as? Int || ($0.name == names[0] && (!names[0].isEmpty || ($0.first == names[1] && $0.last == names[2])))
        }?.id ?? account.newID()
        if !account.contacts.contains(where: { $0.id == contactID }) {
            account.contacts.append(DemoContact(id: contactID, name: names[0], first: names[1], last: names[2]))
        }
        let isExpense = category["type"] as? String == "1"
        let categoryID = account.categories.first { $0.name == categoryName && $0.isExpense == isExpense }?.id ?? account.newID()
        if !account.categories.contains(where: { $0.id == categoryID }) {
            account.categories.append(DemoCategory(id: categoryID, name: categoryName, isExpense: isExpense))
        }
        let labelIDs = (call.json["labels"] as? [[String: Any]] ?? []).map { label in
            let name = label["name"] as? String ?? ""
            if let known = account.labels.first(where: { $0.id == label["id"] as? Int || $0.name == name }) { return known.id }
            account.labels.append(DemoLabel(id: account.newID(), name: name))
            return account.labels[account.labels.count - 1].id
        }
        let entry = DemoEntry(
            id: index.map { account.entries[$0].id } ?? account.newID(), date: call.text("date"), cents: cents, note: call.text("note"),
            latitude: call.json["lat"] as? Double ?? 0, longitude: call.json["lon"] as? Double ?? 0, contact: contactID, category: categoryID,
            labels: labelIDs, files: (call.json["files"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? Int },
            addedBy: index == nil ? 1 : call.json["added_by_id"] as? Int ?? 0)
        if let index { account.entries[index] = entry } else { account.entries.append(entry) }
        account.record(entry, index == nil ? "create" : "update")
        return Answer(account.json(entry: entry), status: index == nil ? 201 : 200)
    }

    // MARK: Contacts, categories and labels

    /// Contacts.
    private static func contacts(_ call: Call, in account: inout DemoAccount) -> Answer {
        if call.method == "GET", call.path.count == 1 {
            let search = call.query["search", default: ""].lowercased()
            let rows = account.contacts.filter { contact in
                search.isEmpty || [contact.name, contact.first, contact.last].contains { $0.lowercased().contains(search) }
            }.sorted { ($0.name, $0.first) < ($1.name, $1.first) }
            return Answer(rows.map { account.json(contact: $0) }, page: call.page, limit: call.query["limit"].flatMap(Int.init) ?? 100)
        }
        let index = account.contacts.firstIndex { $0.id == call.id }
        if call.method == "GET" { return index.map { Answer(account.json(contact: account.contacts[$0])) } ?? .missing }
        if call.method == "DELETE" {
            if account.entries.contains(where: { $0.contact == call.id }) {
                return .refuse("Can not delete contact. It is in use by a ledger entry.")
            }
            account.contacts.removeAll { $0.id == call.id }
            return .done
        }
        var contact = DemoContact(id: index.map { account.contacts[$0].id } ?? account.newID(), name: call.text("name"),
                                  first: call.text("first_name"), last: call.text("last_name"))
        if contact.name.isEmpty, contact.first.isEmpty || contact.last.isEmpty {
            return .refuse(fields: ["name": "A company name or contact first and last name is required."])
        }
        for key in DemoContact.keys { contact.fields[key] = call.text(key) }
        if let index {
            for key in ["fax", "account_number"] { contact.fields[key] = account.contacts[index].fields[key] }
            account.contacts[index] = contact
        } else {
            account.contacts.append(contact)
        }
        return Answer(account.json(contact: contact), status: index == nil ? 201 : 200)
    }

    /// Categories.
    private static func categories(_ call: Call, in account: inout DemoAccount) -> Answer {
        if call.method == "GET" {
            return Answer(account.categories.sorted { $0.name < $1.name }.map { account.json(category: $0) }, page: 1, limit: 1000)
        }
        let index = account.categories.firstIndex { $0.id == call.id }
        if call.method == "DELETE" {
            if account.entries.contains(where: { $0.category == call.id }) {
                return .refuse("Can not delete category. It is in use by a ledger entry.")
            }
            account.categories.removeAll { $0.id == call.id }
            return .done
        }
        let isExpense = call.text("type") == "1"
        let others = account.categories.filter { $0.id != call.id && $0.isExpense == isExpense }.map(\.name)
        if let error = Self.nameError(call.text("name"), in: others, kind: "Category") { return error }
        let category = DemoCategory(id: index.map { account.categories[$0].id } ?? account.newID(), name: call.text("name"), isExpense: isExpense)
        if let index { account.categories[index] = category } else { account.categories.append(category) }
        return Answer(account.json(category: category), status: index == nil ? 201 : 200)
    }

    /// Labels.
    private static func labels(_ call: Call, in account: inout DemoAccount) -> Answer {
        if call.method == "GET" {
            return Answer(account.labels.sorted { $0.name < $1.name }.map { account.json(label: $0) }, page: 1, limit: 1000)
        }
        let index = account.labels.firstIndex { $0.id == call.id }
        if call.method == "DELETE" {
            account.labels.removeAll { $0.id == call.id }
            for row in account.entries.indices { account.entries[row].labels.removeAll { $0 == call.id } }
            return .done
        }
        if let error = Self.nameError(call.text("name"), in: account.labels.filter { $0.id != call.id }.map(\.name), kind: "Label") { return error }
        let label = DemoLabel(id: index.map { account.labels[$0].id } ?? account.newID(), name: call.text("name"))
        if let index { account.labels[index] = label } else { account.labels.append(label) }
        return Answer(account.json(label: label), status: index == nil ? 201 : 200)
    }

    /// The server's complaint about an empty or taken name.
    private static func nameError(_ name: String, in others: [String], kind: String) -> Answer? {
        if name.isEmpty { return .refuse(fields: ["name": "The name field is required."]) }
        if others.contains(where: { $0.lowercased() == name.lowercased() }) { return .refuse(fields: ["name": "\(kind) name is already in use."]) }
        return nil
    }

    // MARK: Files, receipts, log and reports

    /// Uploads.
    private static func files(_ call: Call, in account: inout DemoAccount) -> Answer {
        guard let id = call.form?.store(in: &account) else {
            return .refuse(fields: ["file": "We only allow image and pdf files to be uploaded."])
        }
        return Answer(account.json(file: id), status: 201)
    }

    /// Receipts and how many there were this month. The sample month is December 2026.
    private static func receipts(_ call: Call, in account: inout DemoAccount) -> Answer {
        if call.path.last == "usage" { return Answer(["count": account.receipts.count { $0.createdAt >= "2026-12" }]) }
        if call.method == "GET" {
            let rows = account.receipts.sorted { $0.id > $1.id }.map { account.json(receipt: $0) }
            return Answer(rows, page: call.page, limit: call.query["limit"].flatMap(Int.init) ?? 100)
        }
        guard let form = call.form, let file = form.store(in: &account) else {
            return .refuse(fields: ["file": "We only allow image and pdf files to be uploaded."])
        }
        let receipt = DemoReceipt(id: account.newID(), createdAt: DemoAccount.now(), category: form.fields["category"] ?? "",
                                  labels: form.fields["labels"] ?? "", note: form.fields["note"] ?? "", latitude: form.fields["lat"] ?? "",
                                  longitude: form.fields["lon"] ?? "", file: file)
        account.receipts.append(receipt)
        account.record(receipt)
        return Answer(account.json(receipt: receipt), status: 201)
    }

    /// The log, of the account or of one entry.
    private static func activities(_ call: Call, in account: DemoAccount) -> Answer {
        let entry = call.query["ledger_id"].flatMap(Int.init)
        let rows = account.log.filter { entry == nil || $0.entry == entry }.sorted { $0.id > $1.id }
        return Answer(rows.map { account.json(activity: $0) }, page: call.page, limit: call.query["limit"].flatMap(Int.init) ?? 50)
    }

    /// Reports. The current year is the sample year.
    private static func report(_ call: Call, in account: DemoAccount) -> Answer {
        let name = call.path.last ?? ""
        if name == "income-statement" { return statement(call, in: account) }
        guard name == "pnl-current-year" else { return Answer(account.report(name, query: call.query)) }
        let profit = account.entries.filter { $0.day.hasPrefix("2026") }.map(\.cents).reduce(0, +)
        return Answer(["year": 2026, "value": DemoAccount.amount(profit)] as [String: Any])
    }

    /// The income statement as a PDF, with only its sums. The server asks for both days.
    private static func statement(_ call: Call, in account: DemoAccount) -> Answer {
        guard let start = call.query["start"], let end = call.query["end"] else {
            return .refuse(fields: ["start": "The start field must be a date formatted as YYYY-MM-DD."])
        }
        let totals = DemoAccount.totals(account.entries(from: start, through: end))
        let lines = [account.name, "\(start) to \(end)"] + ["income", "expense", "profit"].map { "\($0): \(totals[$0] ?? 0)" }
        return Answer(pdf: DemoFiles.draw(name: "statement.pdf", title: "Income Statement", lines: lines))
    }
}
#endif
