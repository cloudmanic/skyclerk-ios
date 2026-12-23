//
// EndToEndTestCase.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import CoreLocation
import XCTest

/// Steps of the tests that use the app the way a person does: from Home, against a server, checking what the server kept.
class EndToEndTestCase: EntryUITestCase {
    /// Opens Home as a user, optionally through a proxy.
    func openHome(as user: TestServer, through proxy: TestProxy? = nil, extra: [String: String] = [:]) throws {
        var values = ["SKYCLERK_EMAIL": user.email, "SKYCLERK_PASSWORD": user.password]
        if let proxy { values["SKYCLERK_SERVER_URL"] = proxy.url }
        try launch(signedIn: false, extra: values.merging(extra) { $1 })
        waitFor(element("tab-Ledger"), timeout: 20)
    }

    /// Opens Home on sample data, also when the run has a server.
    func openSample(_ extra: [String: String] = [:]) throws {
        try launch(signedIn: false, extra: ["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0"].merging(extra) { $1 })
        waitFor(element("tab-Ledger"), timeout: 20)
    }

    /// Stops the app and starts it the way a tap on its icon does: nothing reset, nobody signed in by the test.
    func relaunch() {
        app.terminate()
        app.launchEnvironment["SKYCLERK_RESET"] = nil
        app.launchEnvironment["SKYCLERK_EMAIL"] = nil
        app.launchEnvironment["SKYCLERK_PASSWORD"] = nil
        app.launch()
    }

    /// A proxy in front of the server of this run.
    func makeProxy() async throws -> TestProxy { try await TestProxy(to: LocalServer().url) }

    /// Taps ADD INCOME or ADD EXPENSE on Home.
    func openEditor(_ title: String) {
        app.buttons[title].firstMatch.tap()
        waitFor(element("submit"))
        allowLocation()
    }

    /// Fills in the three fields every entry needs.
    func fillEntry(contact: String, category: String, amount: String) {
        type(contact, into: "Contact Name")
        type(category, into: "Category")
        type(amount, into: "Amount")
    }

    /// Signs in through the login screen, starting on the intro.
    func logInByHand(_ email: String, _ password: String) {
        waitFor(element("intro-login"))
        element("intro-login").tap()
        let field = app.textFields["Email Address *"]
        waitFor(field)
        field.tap()
        field.typeText(email)
        typePassword(password, into: app.secureTextFields["Password *"])
        element("login-submit").tap()
        waitFor(element("tab-Ledger"), timeout: 20)
        declinePasswordSaving()
    }

    /// Waits for a toast and checks its text.
    func expectToast(_ text: String, timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        waitFor(element("toast"), timeout: timeout, file: file, line: line)
        XCTAssertEqual(element("toast").label, text, file: file, line: line)
    }

    /// The color inside an element, at a distance in points from its top left corner, or from the right for negative x.
    func color(of element: XCUIElement, x: CGFloat, y: CGFloat) throws -> (red: Int, green: Int, blue: Int) {
        let picture = try XCTUnwrap(element.screenshot().image.cgImage)
        let scale = CGFloat(picture.width) / element.frame.width
        let place = CGRect(x: ((x < 0 ? element.frame.width + x : x) * scale).rounded(), y: (y * scale).rounded(), width: 1, height: 1)
        let dot = try XCTUnwrap(picture.cropping(to: place))
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(dot, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return (Int(pixel[0]), Int(pixel[1]), Int(pixel[2]))
    }

    /// The color at the height of a row's middle, across the whole screen. A combined row's own frame leaves out its empty edges.
    func color(inRow row: XCUIElement, x: CGFloat) throws -> (red: Int, green: Int, blue: Int) {
        try color(of: app, x: x, y: row.frame.midY)
    }

    /// Whether a color is clearly red.
    func isRed(_ color: (red: Int, green: Int, blue: Int)) -> Bool { color.red > color.green + 40 && color.red > color.blue + 40 }

    /// Whether a color is clearly green.
    func isGreen(_ color: (red: Int, green: Int, blue: Int)) -> Bool { color.green > color.red + 10 && color.green > color.blue + 25 }

    /// Whether a color is clearly yellow.
    func isYellow(_ color: (red: Int, green: Int, blue: Int)) -> Bool { color.red > 180 && color.green > 140 && color.blue < 110 }

    /// Today or another day, moved by years, as the app writes it in the date field.
    func fieldDate(yearsAgo: Int = 0) throws -> String {
        let day = try XCTUnwrap(Calendar.current.date(byAdding: .year, value: -yearsAgo, to: Date()))
        return Self.fieldFormat.string(from: day)
    }

    /// The day of a server date in this Mac's time zone, as the app writes it in the date field.
    func fieldDate(of entry: [String: Any]) throws -> String {
        let text = try XCTUnwrap(entry["date"] as? String)
        let whole = text.replacing(/\.\d+/, with: "")
        return Self.fieldFormat.string(from: try XCTUnwrap(ISO8601DateFormatter().date(from: whole)))
    }

    private static let fieldFormat: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "MM/dd/yyyy"
        return format
    }()
}

/// What only the end-to-end tests ask of the server.
extension TestServer {
    /// An object of the account, such as "account/billing".
    func get(_ resource: String) async throws -> [String: Any] {
        let answer = try await send("GET", "/api/v3/\(accountID)/\(resource)", nil)
        return try XCTUnwrap(answer as? [String: Any])
    }

    /// Adds receipts that share one picture.
    func addReceipts(_ count: Int, category: String) async throws {
        let file = try await uploadPicture()
        for index in 1...count {
            _ = try await object("POST", "snapclerk/add-by-file-id", ["file_id": file, "category": "\(category) \(index)", "status": "Pending"])
        }
    }
}
