//
// SkyclerkUITestCase.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Base class for UI tests. Runs on built-in sample data unless the test run was given a server
/// (`make uitest SERVER=local`).
@MainActor
class SkyclerkUITestCase: XCTestCase {
    let app = XCUIApplication()

    /// Stops at the first failure, since later steps depend on earlier ones.
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// The test runner's own environment, filled by `make uitest`.
    private var environment: [String: String] { ProcessInfo.processInfo.environment }

    /// Whether the run talks to a server instead of sample data.
    var usesServer: Bool { !(environment["SKYCLERK_SERVER_URL"] ?? "").isEmpty }

    /// Launches with a clean session. `signedIn` opens Home: with sample data directly, on a server by logging in
    /// with SKYCLERK_EMAIL and SKYCLERK_PASSWORD, and it skips the test when those are missing.
    func launch(signedIn: Bool, extra: [String: String] = [:]) throws {
        var values = ["SKYCLERK_RESET": "1"]
        if usesServer {
            for name in ["SKYCLERK_SERVER_URL", "SKYCLERK_CLIENT_ID", "SKYCLERK_TURNSTILE_TOKEN"] { values[name] = environment[name] }
            if signedIn {
                guard let email = environment["SKYCLERK_EMAIL"], let password = environment["SKYCLERK_PASSWORD"], !email.isEmpty else {
                    throw XCTSkip("Set SKYCLERK_EMAIL and SKYCLERK_PASSWORD to sign in on a server.")
                }
                values["SKYCLERK_EMAIL"] = email
                values["SKYCLERK_PASSWORD"] = password
            }
        } else {
            values["SKYCLERK_DEMO"] = "1"
            values["SKYCLERK_SIGNED_OUT"] = signedIn ? "0" : "1"
        }
        app.launchEnvironment = values.merging(extra) { $1 }
        app.launch()
    }

    /// Finds anything by its accessibility identifier.
    func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    /// Waits for something to appear and fails when it does not.
    func waitFor(_ element: XCUIElement, timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element) did not appear", file: file, line: line)
    }

    /// Scrolls down until something can be tapped. The bottom bar covers what is below it, so existing is not enough.
    @discardableResult
    func scrollTo(_ identifier: String) -> XCUIElement {
        let target = element(identifier)
        waitFor(target)
        for _ in 0..<6 where !target.isHittable || target.frame.maxY > app.frame.maxY - 95 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
        }
        return target
    }

    /// Keeps a picture of the screen in the test results.
    func attachScreenshot(_ name: String) {
        let picture = XCTAttachment(image: upright(XCUIScreen.main.screenshot().image))
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    /// A picture of a turned device carries its turn as a note that the attachment drops, so it is drawn upright first.
    private func upright(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    /// Drags from the left edge the way a person swipes back.
    func swipeFromLeftEdge() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.001, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
    }

    /// Drags across the middle, which newer iOS versions also treat as going back.
    func swipeAcrossContent() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.6))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.6)))
    }
}
