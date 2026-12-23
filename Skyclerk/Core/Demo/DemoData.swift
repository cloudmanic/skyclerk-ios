//
// DemoData.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// JSON in the server's format for the pretend server.
enum DemoData {
    static let me = """
    {"id":1,"first_name":"Jane","last_name":"Doe","email":"demo@example.com","accounts":[\(account(1)),\(account(2))]}
    """

    /// The subscription's status and processor; the launch options can ask for another one than a trial.
    private static let subscription = (LaunchOptions.demoBilling ?? "Trial/None").components(separatedBy: "/")

    static let billing = """
    {"id":1,"payment_processor":"\(subscription.last ?? "")","subscription":"Monthly","status":"\(subscription[0])","trial_expire":"2027-01-05T00:00:00Z"}
    """

    /// Follows the subscription the way the server does.
    static let ping = "{\"status\":\"\(["Expired", "Delinquent"].contains(subscription[0]) ? subscription[0].lowercased() : "ok")\"}"

    static let categories = """
    [{"id":1,"name":"Meals","type":"expense"},{"id":2,"name":"Other Income","type":"income"},{"id":3,"name":"Returns","type":"income"},
    {"id":4,"name":"Sales","type":"income"},{"id":5,"name":"Supplies","type":"expense"},{"id":6,"name":"Taxes and Licenses","type":"expense"},
    {"id":7,"name":"Travel","type":"expense"},{"id":8,"name":"Utilities","type":"expense"},{"id":9,"name":"Rent","type":"expense"}]
    """

    static let contacts = """
    [{"id":1,"name":"","first_name":"Sam","last_name":"Rivera"},{"id":2,"name":"Cascade Design Co","first_name":"","last_name":""},
    {"id":3,"name":"Hawthorne Coffee","first_name":"Ana","last_name":"Lee"}]
    """

    static let receipts = "[\(receipt(id: 3, status: "Pending")),\(receipt(id: 2, status: "Processed")),\(receipt(id: 1, status: "Rejected"))]"

    /// One of the two sample accounts.
    static func account(_ id: Int) -> String {
        #"{"id":\#(id),"owner_id":1,"name":"\#(id == 1 ? "Rose City Studio" : "Side Project")","locale":"en-US","currency":"USD"}"#
    }

    /// A sample receipt.
    static func receipt(id: Int, status: String) -> String {
        #"{"id":\#(id),"created_at":"2026-12-\#(10 + id % 15)T18:00:00Z","status":"\#(status)","contact":"Hawthorne Coffee","category":"Meals","file":{"id":\#(id),"url":"","thumb_600_by_600_url":""}}"#
    }

    /// Two in three sample entries are expenses.
    static func isExpense(_ id: Int) -> Bool { id % 3 != 0 }

    /// The vendor of a sample entry.
    static func vendor(_ id: Int) -> String { ["Hawthorne Coffee", "Cascade Design Co", "Pearl Print Shop"][id % 3] }

    /// A sample entry by id.
    static func entry(_ id: Int) -> String {
        let day = String(format: "%02d", 28 - id % 28)
        let amount = Double(id * 37 % 900) + 0.5
        return entry(id: id, date: "2026-11-\(day)T18:00:00Z", amount: isExpense(id) ? -amount : amount * 10,
                     vendor: vendor(id), category: isExpense(id) ? "Supplies" : "Sales")
    }

    /// An entry in full.
    static func entry(id: Int, date: String, amount: Double, vendor: String, category: String) -> String {
        #"{"id":\#(id),"account_id":1,"date":"\#(date)","amount":\#(amount),"note":"Sample note","lat":45.5231,"lon":-122.6765,"contact":{"id":1,"name":"\#(vendor)","first_name":"","last_name":""},"category":{"id":4,"name":"\#(category)","type":"\#(amount < 0 ? 1 : 2)"},"labels":[{"id":1,"name":"Client Work"}],"files":null}"#
    }
}
#endif
