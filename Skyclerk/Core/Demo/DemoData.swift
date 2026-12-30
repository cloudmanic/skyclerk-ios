//
// DemoData.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// What the pretend server knows when the app starts. It is a small design studio on December 23, 2026.
enum DemoData {
    /// The signed-in user, the owner of both accounts.
    static let owner = DemoPerson(id: 1, first: "Rebecca", last: "Stone", email: "demo@example.com")

    /// The accounts, both or as many as the launch options ask for.
    static func accounts() -> [DemoAccount] {
        switch LaunchOptions.demoBooks {
        case "empty": return [DemoAccount(id: 1, name: "Juniper Studio")]
        case "hard": return [hardYear()]
        default:
            var accounts = Array([studio(), sideProject()].prefix(max(1, LaunchOptions.demoAccounts ?? 2)))
            for index in accounts.indices { accounts[index].isStarred = LaunchOptions.demoStars.contains(accounts[index].id) }
            return accounts
        }
    }

    /// The categories every account starts with. The first ones are income.
    static let categoryNames: (income: [String], expense: [String]) = (
        ["Consulting", "Other Income", "Sales"],
        ["Advertising", "Contract Labor", "Meals", "Office Supplies", "Rent", "Software", "Travel Costs", "Utilities"])

    /// The main account, with a year of entries.
    private static func studio() -> DemoAccount {
        var account = DemoAccount(id: 1, name: "Juniper Studio")
        account.contacts = contacts
        account.addLabels(["Client A", "Marketing", "Reimbursable", "Tax Deductible", "Travel"])
        account.addEntries(entries)
        account.people.append(DemoPerson(id: 2, first: "Theo", last: "Grant", email: "theo@example.com"))
        account.invites = [DemoPerson(id: 1, first: "Nina", last: "Alvarez", email: "nina@example.com", message: "Have a look at our books.")]
        account.addReceipts()
        account.buildLog()
        return account
    }

    /// The studio after one job that cost far more than the year brought in, kept in euros, with names too long for
    /// any row. It shows what a layout does with a loss, a huge amount, long text and another currency.
    private static func hardYear() -> DemoAccount {
        var account = DemoAccount(id: 1, name: "Juniper Studio & Partners International Design Cooperative")
        account.locale = "de-DE"
        account.currency = "EUR"
        account.contacts = contacts + [DemoContact(id: 13, name: "A Very Long Business Name That Keeps Going And Going LLC")]
        account.categories.append(DemoCategory(id: account.newID(), name: "Professional Services And Subcontracted Design Work", isExpense: true))
        account.addLabels(["Client A", "Marketing", "Reimbursable", "Tax Deductible", "Travel"])
        account.addEntries(entries + """

        2026-12-05|A Very Long Business Name That Keeps Going And Going LLC|Professional Services And Subcontracted Design Work|-1234567.89|Marketing|A job that went wrong||
        """)
        account.buildLog()
        return account
    }

    /// A second account with little in it.
    private static func sideProject() -> DemoAccount {
        var account = DemoAccount(id: 2, name: "Side Project")
        account.contacts = [
            DemoContact(id: 101, name: "Maple Market"),
            DemoContact(id: 102, name: "Signal Press", fields: ["email": "orders@signalpress.example.com"]),
        ]
        account.addLabels(["Weekend"])
        account.addEntries("""
        2026-11-14|Signal Press|Advertising|-45.00||Flyers||
        2026-11-29|Maple Market|Sales|180.00|Weekend|Holiday market||
        2026-12-13|Maple Market|Sales|236.50|Weekend|Holiday market||
        """)
        account.buildLog()
        return account
    }

    /// The studio's companies and people.
    private static let contacts = [
        DemoContact(id: 1, name: "Acme Design", first: "Olivia", last: "Hart", fields: [
            "email": "olivia@acme.example.com", "phone": "503-555-0142", "fax": "503-555-0143", "website": "https://acme.example.com",
            "account_number": "AC-1042", "address": "120 Alder Street", "city": "Portland", "state": "OR", "zip": "97204",
            "country": "United States", "twitter": "acmedesign", "facebook": "acmedesign", "linkedin": "acme-design"]),
        DemoContact(id: 2, name: "Bluebird Coffee", fields: [
            "phone": "503-555-0117", "website": "https://bluebird.example.com", "address": "8 Market Square", "city": "Portland",
            "state": "OR", "zip": "97209", "country": "United States"]),
        DemoContact(id: 3, name: "Cascade Hosting", fields: [
            "email": "billing@cascadehosting.example.com", "website": "https://cascadehosting.example.com", "account_number": "88213"]),
        DemoContact(id: 4, name: "Delta Airlines", fields: ["phone": "800-555-0199", "account_number": "2204518830"]),
        DemoContact(id: 5, name: "Evergreen Credit Union", fields: [
            "phone": "503-555-0160", "address": "400 Main Street", "city": "Beaverton", "state": "OR", "zip": "97005",
            "country": "United States"]),
        DemoContact(id: 6, name: "", first: "Jane", last: "Doe", fields: [
            "email": "jane@example.com", "phone": "206-555-0134", "city": "Seattle", "state": "WA", "country": "United States",
            "linkedin": "jane-doe"]),
        DemoContact(id: 7, name: "", first: "Marcus", last: "Lee", fields: [
            "email": "marcus@example.com", "phone": "971-555-0108", "website": "https://marcuslee.example.com",
            "address": "2215 Hill Road", "city": "Salem", "state": "OR", "zip": "97301", "country": "United States",
            "twitter": "marcusdraws"]),
        DemoContact(id: 8, name: "Northwind Traders", first: "Peter", last: "Voss", fields: [
            "email": "peter@northwind.example.com", "phone": "360-555-0171", "website": "https://northwind.example.com",
            "account_number": "NW-77", "address": "31 Harborview Lane", "city": "Vancouver", "state": "WA", "zip": "98660",
            "country": "United States", "facebook": "northwindtraders"]),
        DemoContact(id: 9, name: "Office Depot", fields: ["phone": "503-555-0125", "city": "Portland", "state": "OR"]),
        DemoContact(id: 10, name: "Parkside Properties", first: "Helen", last: "Brooks", fields: [
            "email": "helen@parkside.example.com", "phone": "503-555-0188", "address": "77 Park Avenue", "city": "Portland",
            "state": "OR", "zip": "97205", "country": "United States"]),
        DemoContact(id: 11, name: "", first: "Priya", last: "Patel", fields: ["email": "priya@example.com"]),
        DemoContact(id: 12, name: "Signal Press", fields: ["email": "orders@signalpress.example.com", "phone": "503-555-0150"]),
    ]

    /// The studio's year, one entry a line: date, contact, category, amount, labels, note, files, position.
    /// It adds up to 12,851.60 of income, 10,675.48 of expenses and 2,176.12 of profit; keep that when changing a line.
    private static let entries = """
    2026-01-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-01-08|Cascade Hosting|Software|-149.70|Tax Deductible|Software license||
    2026-01-13|Bluebird Coffee|Meals|-24.80|Tax Deductible|Client lunch||
    2026-01-18|Office Depot|Office Supplies|-96.40||Office supplies||
    2026-01-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-01-24|Jane Doe|Consulting|137.60||Design advice||
    2026-02-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-02-08|Bluebird Coffee|Meals|-31.50|Tax Deductible|Client lunch||
    2026-02-13|Marcus Lee|Contract Labor|-300.00|Marketing|Illustration work||
    2026-02-15|Acme Design|Sales|200.00|Client A|Print design||
    2026-02-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-02-24|Priya Patel|Consulting|224.05||Design advice||
    2026-03-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-03-08|Delta Airlines|Travel Costs|-241.50|Travel|Flight to a client||
    2026-03-13|Bluebird Coffee|Meals|-19.75|Tax Deductible|Client lunch||
    2026-03-15|Northwind Traders|Sales|300.00|Marketing|Print design||
    2026-03-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-03-24|Acme Design|Consulting|304.45|Client A|Design advice||
    2026-04-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-04-08|Marcus Lee|Contract Labor|-300.00|Marketing|Illustration work||
    2026-04-13|Office Depot|Office Supplies|-42.15||Office supplies||
    2026-04-15|Acme Design|Sales|250.00|Client A|Print design||
    2026-04-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-04-24|Jane Doe|Consulting|276.05||Design advice||
    2026-05-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-05-08|Marcus Lee|Contract Labor|-300.00|Marketing|Illustration work||
    2026-05-13|Bluebird Coffee|Meals|-44.60|Tax Deductible|Client lunch||
    2026-05-15|Northwind Traders|Sales|375.00|Marketing|Print design||
    2026-05-18|Cascade Hosting|Software|-29.50|Tax Deductible|Software license||
    2026-05-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-05-24|Priya Patel|Consulting|426.85||Design advice||
    2026-06-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-06-08|Bluebird Coffee|Meals|-28.35|Tax Deductible|Client lunch||
    2026-06-13|Office Depot|Office Supplies|-38.00||Office supplies||
    2026-06-15|Acme Design|Sales|250.00|Client A|Print design||
    2026-06-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-06-24|Acme Design|Consulting|307.75|Client A|Design advice||
    2026-07-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-07-08|Marcus Lee|Contract Labor|-300.00|Marketing|Illustration work||
    2026-07-13|Bluebird Coffee|Meals|-52.10|Tax Deductible|Client lunch||
    2026-07-15|Northwind Traders|Sales|250.00|Marketing|Print design||
    2026-07-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-07-24|Jane Doe|Consulting|322.45||Design advice||
    2026-08-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-08-08|Marcus Lee|Contract Labor|-300.00|Marketing|Illustration work||
    2026-08-13|Cascade Hosting|Software|-29.50|Tax Deductible|Software license||
    2026-08-15|Acme Design|Sales|350.00|Client A|Print design||
    2026-08-18|Bluebird Coffee|Meals|-17.90|Tax Deductible|Client lunch||
    2026-08-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-08-24|Priya Patel|Consulting|513.30||Design advice||
    2026-09-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-09-08|Marcus Lee|Contract Labor|-300.00|Marketing|Illustration work||
    2026-09-13|Bluebird Coffee|Meals|-52.80|Tax Deductible|Client lunch||
    2026-09-15|Northwind Traders|Sales|400.00|Marketing|Print design||
    2026-09-18|Office Depot|Office Supplies|-42.00||Office supplies||
    2026-09-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-09-24|Acme Design|Consulting|574.95|Client A|Design advice||
    2026-10-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-10-02|Cascade Hosting|Software|-29.00|Tax Deductible|Extra storage||
    2026-10-06|Bluebird Coffee|Meals|-16.25|Client A|Coffee with Acme||
    2026-10-08|Priya Patel|Consulting|95.00||Resume layout||
    2026-10-09|Signal Press|Advertising|-120.00|Marketing|Postcard mailing||
    2026-10-13|Office Depot|Office Supplies|-48.95||Folders and pens||
    2026-10-14|Acme Design|Sales|310.00|Client A|Business cards||
    2026-10-15|Marcus Lee|Contract Labor|-600.00|Marketing|October illustration work||
    2026-10-16|Bluebird Coffee|Meals|-27.30||Team lunch||
    2026-10-19|Acme Design|Consulting|243.15|Client A|Style guide updates||
    2026-10-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan||
    2026-10-21|Delta Airlines|Travel Costs|-118.50|Travel|Seat and bag fees||
    2026-10-22|Jane Doe|Consulting|180.00||Color palette session||
    2026-10-27|Northwind Traders|Sales|640.00|Marketing|Autumn flyers||
    2026-10-28|Bluebird Coffee|Meals|-35.60|Tax Deductible|Lunch with Northwind||
    2026-10-30|Evergreen Credit Union|Other Income|125.00||New account bonus||
    2026-11-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-11-03|Cascade Hosting|Software|-29.00|Tax Deductible|Extra storage||
    2026-11-04|Bluebird Coffee|Meals|-18.90||Team breakfast||
    2026-11-05|Northwind Traders|Sales|225.00||Product labels||
    2026-11-06|Signal Press|Advertising|-80.00|Marketing|Newspaper ad||
    2026-11-09|Acme Design|Consulting|402.05|Client A|Website planning||
    2026-11-10|Office Depot|Office Supplies|-57.30||Printer paper|printer-paper.jpeg|
    2026-11-12|Acme Design|Sales|450.00|Client A|Brochure layout||
    2026-11-13|Bluebird Coffee|Meals|-22.40|Client A|Lunch with Jane||
    2026-11-16|Marcus Lee|Contract Labor|-1200.00|Marketing|November illustration work|marcus-lee-november.pdf|
    2026-11-17|Jane Doe|Consulting|260.00|Client A|Brand workshop||
    2026-11-18|Delta Airlines|Travel Costs|-240.00|Travel|Flight to the trade show||
    2026-11-19|Bluebird Coffee|Meals|-41.15|Travel,Tax Deductible|Dinner at the trade show||47.6062,-122.3321
    2026-11-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan|hosting-invoice.pdf|
    2026-11-23|Priya Patel|Consulting|140.00||Portfolio review||
    2026-11-24|Northwind Traders|Sales|980.00|Marketing|Trade show banners||
    2026-12-01|Parkside Properties|Rent|-200.00||Studio rent||
    2026-12-03|Cascade Hosting|Software|-29.00|Tax Deductible|Extra storage||
    2026-12-04|Office Depot|Office Supplies|-24.85|Tax Deductible|Mailing tubes||
    2026-12-07|Bluebird Coffee|Meals|-38.20|Tax Deductible|Lunch with Marcus||
    2026-12-08|Signal Press|Advertising|-120.00|Marketing|Postcard mailing||
    2026-12-10|Priya Patel|Consulting|35.00||Font license question||
    2026-12-12|Northwind Traders|Sales|2675.50|Marketing,Client A|Spring catalog, first half|catalog-cover.jpeg,signed-quote.pdf,delivery-note.jpeg|
    2026-12-14|Marcus Lee|Contract Labor|-1200.00|Marketing|December illustration work|marcus-lee-december.pdf|
    2026-12-15|Office Depot|Office Supplies|-63.18||Paper and ink|office-depot.jpeg|
    2026-12-17|Delta Airlines|Travel Costs|-412.60|Travel,Client A|Flight to the January kickoff||
    2026-12-18|Jane Doe|Consulting|85.00|Client A|One hour of design advice||
    2026-12-20|Cascade Hosting|Software|-79.00|Tax Deductible|Monthly hosting plan|hosting-invoice.pdf|
    2026-12-21|Bluebird Coffee|Meals|-14.75|Client A,Tax Deductible|Coffee with Acme about the new site||45.5231,-122.6765
    2026-12-22|Acme Design|Sales|420.00|Client A|Holiday card artwork||
    2026-12-23|Acme Design|Consulting|123.45||Logo review call||
    """
}
#endif
