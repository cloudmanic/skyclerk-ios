//
// DashboardTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The Dashboard and the screens behind it: reports, the income statement and the log.
final class DashboardTests: SkyclerkUITestCase {
    /// The first row of the log that leads somewhere.
    private var firstActivity: XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'activity-'")).firstMatch
    }

    /// The headline says what the year made, the chooser changes its stretch of time, and the chart reads out
    /// whichever month is tapped.
    func testHeadlineAndMonths() throws {
        try launch(signedIn: true)
        waitFor(element("dashboard-headline"))
        waitFor(element("dashboard-insight"))
        if !usesServer {
            XCTAssertEqual(element("dashboard-headline").label, "You made $2,176.12 this year.")
            app.buttons["Month"].firstMatch.tap()
            XCTAssertEqual(element("dashboard-headline").label, "You made $1,157.37 this month.")
            app.buttons["Year"].firstMatch.tap()
            XCTAssertEqual(element("dashboard-headline").label, "You made $2,176.12 this year.")
            XCTAssertEqual(scrollTo("month-name").label, "December 2026")
            element("month-2026-11").tap()
            XCTAssertEqual(element("month-name").label, "November 2026")
            XCTAssertTrue(element("month-readout").label.contains("$489.30"), element("month-readout").label)
            element("month-2026-01").tap()
            XCTAssertEqual(element("month-name").label, "January 2026")
            XCTAssertTrue(element("month-readout").label.contains("loss"), element("month-readout").label)
        }
        attachScreenshot("Dashboard")
        scrollTo("dashboard-spending")
        scrollTo("All activity")
        attachScreenshot("Dashboard lists")
    }

    /// Reports opens from the chart, switches report and days, and leads on to the income statement and back.
    func testReportsAndStatement() throws {
        try launch(signedIn: true)
        waitFor(element("open-reports"))
        element("open-reports").tap()
        waitFor(element("report-export"))
        waitFor(element("report-table"))
        XCTAssertFalse(element("tab-add").exists, "The bottom bar belongs to first screens only")
        XCTAssertTrue(element("report-export").isEnabled)
        XCTAssertEqual(element("Report").value as? String, "Profit & Loss by Category")
        attachScreenshot("Reports")

        element("Report").tap()
        waitFor(element("picker"))
        app.buttons["Income by Contact"].firstMatch.tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        XCTAssertEqual(element("Report").value as? String, "Income by Contact")
        waitFor(element("report-table"))
        if !usesServer {
            XCTAssertEqual(element("report-chart-name").label, "Total income")
            let bar = element("report-bar-Northwind Traders")
            waitFor(bar)
            bar.tap()
            XCTAssertEqual(element("report-chart-name").label, "Northwind Traders")
            attachScreenshot("Reports income by contact")
        }

        element("range-lastYear").tap()
        if !usesServer {
            waitFor(element("report-empty"))
            XCTAssertFalse(element("report-export").isEnabled)
            attachScreenshot("Reports empty")
        }
        element("range-thisYear").tap()
        waitFor(element("report-table"))

        scrollTo("Income Statement").tap()
        waitFor(element("statement-profit"))
        waitFor(element("statement-share-csv"))
        XCTAssertTrue(element("statement-share-pdf").isEnabled)
        if !usesServer {
            XCTAssertTrue(element("statement-Total income").label.contains("$12,851.60"), element("statement-Total income").label)
            XCTAssertTrue(element("statement-profit").label.contains("$2,176.12"), element("statement-profit").label)
        }
        attachScreenshot("Income statement")
        element("back").tap()
        waitFor(element("report-export"))
        element("back").tap()
        waitFor(element("tab-add"))
    }

    /// The export key hands the file to the system's share sheet.
    func testExportOpensTheShareSheet() throws {
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "reports"])
        waitFor(element("report-table"))
        element("report-export").tap()
        let sheet = app.otherElements["ActivityListView"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 10) || app.navigationBars["UIActivityContentView"].waitForExistence(timeout: 5),
                      "The share sheet did not open")
        attachScreenshot("Reports share sheet")
    }

    /// The PDF key fetches the statement and hands it to the system's share sheet, and is ready again after that.
    func testStatementPDFOpensTheShareSheet() throws {
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "income-statement"])
        waitFor(element("statement-profit"))
        let key = app.buttons["statement-share-pdf"]
        key.tap()
        let sheet = app.otherElements["ActivityListView"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 15) || app.navigationBars["UIActivityContentView"].waitForExistence(timeout: 5),
                      "The share sheet did not open")
        attachScreenshot("Statement share sheet")
        XCTAssertTrue(key.isEnabled)
    }

    /// While the PDF is on its way both keys rest, and other days call it off.
    func testStatementPDFWaits() throws {
        guard !usesServer else { throw XCTSkip("Only the sample server can be told to be slow.") }
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "income-statement", "SKYCLERK_DEMO_HOLD": "/reports/income-statement"])
        waitFor(element("statement-profit"))
        let key = app.buttons["statement-share-pdf"]
        key.tap()
        let rests = NSPredicate(format: "isEnabled == false"), isReady = NSPredicate(format: "isEnabled == true")
        wait(for: [expectation(for: rests, evaluatedWith: key)], timeout: 5)
        XCTAssertFalse(element("statement-share-csv").isEnabled)
        attachScreenshot("Statement PDF loading")
        element("range-thisMonth").tap()
        wait(for: [expectation(for: isReady, evaluatedWith: key)], timeout: 5)
        XCTAssertFalse(app.otherElements["ActivityListView"].firstMatch.waitForExistence(timeout: 11), "A PDF of other days was shared")
    }

    /// The log opens from the Dashboard, its rows lead to their entries, and it pages.
    func testActivity() throws {
        try launch(signedIn: true)
        scrollTo("All activity").tap()
        waitFor(element("back"))
        waitFor(firstActivity)
        attachScreenshot("Activity")
        // On a server the first row that opens can lie far down, behind rows of entries that are gone. Short drags,
        // because a swipe could carry it past the top.
        for _ in 0..<30 where !firstActivity.isHittable || firstActivity.frame.maxY > element("back").frame.minY - 8 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
        }
        firstActivity.tap()
        XCTAssertTrue(firstActivity.waitForNonExistence(timeout: 5), "The row did not open its entry")
        waitFor(element("back"))
        element("back").tap()
        waitFor(firstActivity)
        guard !usesServer else { return }
        XCTAssertTrue(element("activity-range").label.hasPrefix("Viewing 1–25 of "), element("activity-range").label)
        // The key is at the end of twenty-five rows, further than the shared helper scrolls.
        let more = element("load-more")
        for _ in 0..<12 where !more.isHittable || more.frame.maxY > element("back").frame.minY - 8 { app.swipeUp(velocity: .fast) }
        more.tap()
        let longer = NSPredicate(format: "label BEGINSWITH 'Viewing 1–50 of '")
        wait(for: [expectation(for: longer, evaluatedWith: element("activity-range"))], timeout: 10)
        attachScreenshot("Activity more")
    }

    /// A new account is welcomed in place of the charts, and the three keys start an entry or a receipt.
    func testFirstRunWelcome() throws {
        // On a server only the seeded user without entries sees a first run.
        guard !usesServer || (ProcessInfo.processInfo.environment["SKYCLERK_EMAIL"] ?? "").hasPrefix("empty@") else {
            throw XCTSkip("Needs an account without entries.")
        }
        try launch(signedIn: true, extra: ["SKYCLERK_DEMO_BOOKS": "empty"])
        waitFor(element("dashboard-welcome"))
        XCTAssertEqual(element("dashboard-welcome").label, "Welcome to your new Skyclerk account!")
        XCTAssertFalse(element("open-reports").exists, "Charts are not shown empty")
        for key in ["welcome-add-income", "welcome-add-expense", "welcome-snap-receipt"] { waitFor(element(key)) }
        attachScreenshot("Dashboard first run")
        element("welcome-add-expense").tap()
        waitFor(element("close"))
        element("close").tap()
        waitFor(element("dashboard-welcome"))
    }

    /// On a window wide enough the screens use a grid beside the sidebar. The pictures of the wide layout
    /// come from here, since only a test can turn the simulator.
    func testWideLayouts() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Needs an iPad, which is wide in landscape.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for look in ["light", "dark"] {
            try launch(signedIn: true, extra: ["SKYCLERK_LOOK": look])
            waitFor(element("dashboard-headline"))
            waitFor(element("open-reports"))
            XCTAssertFalse(element("tab-add").exists, "The sidebar has its own add keys")
            settleAndShoot("wide-dashboard-\(look)")
            element("open-reports").tap()
            waitFor(element("report-table"))
            settleAndShoot("wide-reports-\(look)")
            element("Income Statement").tap()
            waitFor(element("statement-profit"))
            settleAndShoot("wide-statement-\(look)")
            element("back").tap()
            element("back").tap()
            scrollTo("All activity").tap()
            waitFor(firstActivity)
            settleAndShoot("wide-activity-\(look)")
        }
        if !usesServer {
            try launch(signedIn: true, extra: ["SKYCLERK_DEMO_BOOKS": "empty"])
            waitFor(element("dashboard-welcome"))
            settleAndShoot("wide-first-run-light")
            try launch(signedIn: true, extra: ["SKYCLERK_DEMO_BOOKS": "hard"])
            waitFor(element("dashboard-headline"))
            settleAndShoot("wide-hard-light")
        }
    }
}
