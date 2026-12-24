//
// DashboardSupport.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
@testable import Skyclerk

/// Values the Dashboard suites share: fixed days in one time zone, and lines of the log.
enum Sample {
    /// A calendar in UTC, so a test means the same day on every machine.
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// A moment from text such as "2026-12-23" or "2026-12-23T16:12:00Z".
    static func date(_ text: String) -> Date { ServerDate.parse(text.count == 10 ? "\(text)T00:00:00Z" : text)! }

    /// Noon of a day on this machine's calendar, for code that asks the server in the phone's own time zone.
    static func local(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    /// A range between two days.
    static func range(_ start: String, _ end: String) -> ReportRange { ReportRange(start: date(start), end: date(end)) }

    /// One line of the log as the server writes it.
    static func activityJSON(id: Int = 1, at time: String = "2026-12-23T16:12:00Z", action: String = "income", change: String = "create",
                             name: String = "Acme Design", amount: String = "123.45", user: String = "Jane", ledger: Int = 41,
                             opens: Bool = true, receipt: Int = 0, message: String = "The server's sentence.") -> String {
        """
        {"id":\(id),"created_at":"\(time)","account_id":7,"user_id":3,"user":{"id":3,"first_name":"\(user)"},"action":"\(action)",
        "sub_action":"\(change)","name":"\(name)","amount":\(amount),"ledger_id":\(ledger),"ledger":{"id":\(opens ? ledger : 0)},
        "snapclerk_id":\(receipt),"message":"\(message)"}
        """
    }

    /// One line of the log, decoded the way the client does.
    static func activity(id: Int = 1, at time: String = "2026-12-23T16:12:00Z", action: String = "income", change: String = "create",
                         name: String = "Acme Design", amount: String = "123.45", user: String = "Jane", ledger: Int = 41,
                         opens: Bool = true, receipt: Int = 0, message: String = "The server's sentence.") -> Activity {
        let json = activityJSON(id: id, at: time, action: action, change: change, name: name, amount: amount, user: user, ledger: ledger,
                                opens: opens, receipt: receipt, message: message)
        return try! JSONCoding.decoder().decode(Activity.self, from: Data(json.utf8))
    }

    /// An account that keeps its books in euros, written the German way.
    static let euros = Account(id: 7, ownerID: 3, name: "Studio", locale: "de-DE", currency: "EUR")
}
