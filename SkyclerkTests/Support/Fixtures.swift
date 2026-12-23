//
// Fixtures.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

/// Responses with every key the Go models write, including the ones the app ignores.
enum Fixtures {
    static let user = """
    {"id":3,"first_name":"Jane","last_name":"Doe","email":"jane@example.com","status":"Active","last_activity":"2026-12-01T08:00:00.123456789Z",
    "accounts":[{"id":7,"owner_id":3,"name":"First","locale":"en-US","currency":"USD","last_activity":"2026-12-01T08:00:00Z"},
    {"id":8,"owner_id":3,"name":"Second","locale":"en-US","currency":"USD","last_activity":"2026-12-01T08:00:00Z"}]}
    """

    static let ledger = """
    {"id":41,"account_id":7,"date":"2026-03-05T12:30:00-08:00","amount":-45.67,"note":"Paper","lat":45.5,"lon":-122.6,
    "contact":{"id":5,"account_id":7,"name":"","first_name":"Sam","last_name":"Rivera","email":"sam@example.com"},
    "category":{"id":6,"account_id":7,"name":"Supplies","type":"1"},
    "labels":[{"id":2,"account_id":7,"name":"Office"}],
    "files":[{"id":9,"name":"a.jpg","type":"image/jpeg","size":10,"url":"https://files.example.com/a?x=1&y=2","thumb_600_by_600_url":"https://files.example.com/t"}]}
    """

    static let receipt = """
    {"id":12,"created_at":"2026-12-01T08:00:00Z","account_id":7,"status":"Processed","file":{"id":1,"url":"","thumb_600_by_600_url":""},
    "amount":3.5,"contact":"Cafe","category":"Meals","labels":"","note":"","lat":0,"lon":0,"ledger_id":4,"processed_at":"0001-01-01T00:00:00Z"}
    """

    static let billing = """
    {"id":1,"payment_processor":"Apple In-App","subscription":"Yearly","status":"Active","trial_expire":"0001-01-01T00:00:00Z",
    "current_period_start":"2026-01-01T00:00:00Z","current_period_end":"2027-01-01T00:00:00Z","card_brand":"","card_last_4":""}
    """
}
