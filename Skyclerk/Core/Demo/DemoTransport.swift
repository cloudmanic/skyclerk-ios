//
// DemoTransport.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// A pretend server with a little sample data, so screens can be built and tested without a network.
/// Creating and deleting work until the app quits.
struct DemoTransport: HTTPTransport {
    /// What the pretend server remembers.
    private struct State: Sendable {
        var deleted: Set<Int> = []
        var created: [String] = []
        var labels = ["Client Work", "Home Office", "Reimbursable", "Tax Deductible"]
        var nextID = 9000
    }

    private let state = Locked(State())

    /// Answers a request after a short pause, so loading states are visible. Sending a picture takes longer, as it would.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url!
        let isUpload = request.httpMethod == "POST" && url.path().hasSuffix("/files")
        try await Task.sleep(for: .milliseconds(isUpload ? 3000 : 150))
        let (status, body, lastPage) = answer(request, path: url.path())
        let headers = ["Content-Type": "application/json", "X-Last-Page": lastPage ? "true" : "false"]
        return (Data(body.utf8), HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!)
    }

    /// Picks the answer for a path.
    private func answer(_ request: URLRequest, path: String) -> (Int, String, Bool) {
        let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let page = query.first { $0.name == "page" }?.value.flatMap(Int.init) ?? 1
        let account = path.split(separator: "/").dropFirst(2).first.flatMap { Int($0) } ?? 1
        let resource = path.split(separator: "/").dropFirst(3).joined(separator: "/")
        let sent = (request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:]
        switch (request.httpMethod ?? "GET", path, resource) {
        case (_, "/oauth/token", _):
            if (sent["password"] as? String)?.contains("wrong") == true {
                return (400, #"{"error":"Sorry, we could not find your account."}"#, false)
            }
            return (200, #"{"access_token":"demo","user_id":1,"token_type":"bearer"}"#, false)
        case (_, "/register", _): return (200, #"{"access_token":"demo","user_id":1,"account_id":1}"#, false)
        case (_, "/registration-config", _): return (200, #"{"site_key":"1x00000000000000000000AA"}"#, false)
        case (_, "/oauth/me", _): return (200, DemoData.me, false)
        case (_, _, "ping"): return (200, DemoData.ping, false)
        case (_, _, "reports/pnl-current-year"): return (200, #"{"year":2026,"value":12450.75}"#, false)
        case (_, _, "account/billing"): return (200, DemoData.billing, false)
        case (_, _, "account"): return (200, DemoData.account(account), false)
        case (_, _, "account/delete"): return (200, "[]", false)
        case (_, _, "categories"): return (200, DemoData.categories, true)
        case (_, _, "contacts"): return (200, DemoData.contacts, true)
        case ("GET", _, "labels"):
            let rows = state.value.labels.enumerated().map { #"{"id":\#($0.offset + 1),"account_id":1,"name":"\#($0.element)"}"# }
            return (200, "[\(rows.joined(separator: ","))]", true)
        case ("POST", _, "labels"):
            let name = sent["name"] as? String ?? ""
            if name.isEmpty { return (400, #"{"errors":{"name":"The name field is required."}}"#, false) }
            let id = state.update { $0.labels.append(name); return $0.labels.count }
            return (201, #"{"id":\#(id),"account_id":1,"name":"\#(name)"}"#, false)
        case ("GET", _, "snapclerk"): return (200, page == 1 ? DemoData.receipts : "[]", true)
        case ("POST", _, "snapclerk"): return (201, DemoData.receipt(id: 99, status: "Pending"), false)
        case ("POST", _, "files"): return (201, #"{"id":77,"name":"photo.jpeg","type":"image/jpeg","size":1,"url":"","thumb_600_by_600_url":""}"#, false)
        case ("POST", _, "ledger"): return create(sent)
        case ("GET", _, "ledger"):
            let kind = query.first { $0.name == "type" }?.value ?? ""
            let search = (query.first { $0.name == "search" }?.value ?? "").lowercased()
            return list(page: page, kind: kind, search: search)
        case let (method, _, item) where item.hasPrefix("ledger/"):
            let id = Int(item.dropFirst(7)) ?? 0
            if method == "DELETE" {
                state.update { _ = $0.deleted.insert(id) }
                return (204, "", false)
            }
            return (200, DemoData.entry(id), false)
        default: return (204, "", false)
        }
    }

    /// Lists 25 sample entries a page, two pages in all.
    private func list(page: Int, kind: String, search: String) -> (Int, String, Bool) {
        let current = state.value
        let rows = (1...40).filter { id in
            !current.deleted.contains(id)
                && (kind.isEmpty || DemoData.isExpense(id) == (kind == "expense"))
                && (search.isEmpty || DemoData.vendor(id).lowercased().contains(search))
        }.map(DemoData.entry)
        let all = (kind.isEmpty && search.isEmpty ? current.created : []) + rows
        let start = min((page - 1) * 25, all.count)
        let end = min(start + 25, all.count)
        return (200, "[\(all[start..<end].joined(separator: ","))]", end == all.count)
    }

    /// Checks an entry the way the server does and remembers it.
    private func create(_ sent: [String: Any]) -> (Int, String, Bool) {
        let amount = (sent["amount"] as? NSNumber)?.doubleValue ?? 0
        let contact = (sent["contact"] as? [String: Any])?["name"] as? String ?? ""
        let category = (sent["category"] as? [String: Any])?["name"] as? String ?? ""
        var errors: [String] = []
        if amount == 0 { errors.append(#""amount":"The amount field is required.""#) }
        if category.isEmpty { errors.append(#""category":"Category name is required.""#) }
        if contact.isEmpty { errors.append(#""contact":"A company name or contact first and last name is required.""#) }
        if !errors.isEmpty { return (400, #"{"errors":{\#(errors.joined(separator: ","))}}"#, false) }
        let date = sent["date"] as? String ?? ""
        let body = state.update { state in
            state.nextID += 1
            let entry = DemoData.entry(id: state.nextID, date: date, amount: amount, vendor: contact, category: category)
            state.created.insert(entry, at: 0)
            return entry
        }
        return (201, body, false)
    }
}
#endif
