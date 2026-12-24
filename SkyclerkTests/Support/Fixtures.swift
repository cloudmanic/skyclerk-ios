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
    {"id":41,"account_id":7,"added_by_id":3,"date":"2026-03-05T12:30:00-08:00","amount":-45.67,"note":"Paper","lat":45.5,"lon":-122.6,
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

    static let contact = """
    {"id":5,"account_id":7,"name":"Acme","first_name":"Sam","last_name":"Rivera","address":"1 Main St","city":"Portland","state":"OR","zip":"97201",
    "phone":"555-0100","fax":"555-0101","website":"https://acme.example.com","account_number":"A-1","avatar_url":"https://files.example.com/p?a=1&b=2",
    "email":"sam@example.com","twitter":"acme","facebook":"acmefb","linkedin":"acmeli","country":"US"}
    """

    static let processedReceipt = """
    {"id":13,"account_id":7,"created_at":"2026-12-01T08:00:00Z","added_by_id":3,"status":"Processed","file_id":9,
    "file":{"id":9,"account_id":7,"name":"r.pdf","type":"application/pdf","size":2048,"url":"https://files.example.com/r","thumb_600_by_600_url":""},
    "ledger_id":41,"amount":-12.5,"contact":"Cafe","category":"Meals","labels":"Client A, Travel","note":"Lunch","lat":"45.5","lon":"-122.6",
    "processed_at":"2026-12-02T09:00:00Z"}
    """

    static let activities = """
    [{"id":9,"created_at":"2026-12-03T08:00:00Z","account_id":7,"user_id":3,"user":{"id":3,"first_name":"Jane","last_name":"Doe","accounts":null},
    "action":"income","sub_action":"create","name":"Acme","amount":123.45,"ledger_id":41,"ledger":\(ledger),"contact_id":0,"label_id":0,
    "category_id":0,"snapclerk_id":0,"message":"Jane created an income ledger entry of 123.45 from Acme."},
    {"id":8,"created_at":"2026-12-02T08:00:00Z","account_id":7,"user_id":3,"user":{"id":3,"first_name":"Jane"},"action":"expense","sub_action":"delete",
    "name":"Acme","amount":-5,"ledger_id":40,"ledger":{"id":0},"snapclerk_id":0,"message":"Jane deleted an expense ledger entry of -5.00 for Acme."},
    {"id":7,"created_at":"2026-12-01T08:00:00Z","account_id":7,"user_id":3,"user":{"id":3,"first_name":"Jane"},"action":"snapclerk","sub_action":"create",
    "name":"","amount":0,"ledger_id":0,"ledger":{"id":0},"snapclerk_id":13,"message":"Jane uploaded a new receipt to be reviewed."}]
    """

    static let summary = """
    {"years":[{"year":2026,"count":12}],"labels":[{"id":2,"name":"Office","count":3}],"categories":[{"id":6,"name":"Supplies","count":4}]}
    """
}
