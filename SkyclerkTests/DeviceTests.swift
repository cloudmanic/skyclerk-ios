//
// DeviceTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
import UIKit
@testable import Skyclerk

/// Photos and the security check.
struct DeviceTests {
    /// Draws a plain photo of a pixel size, stored sideways when asked.
    private func photo(_ width: CGFloat, _ height: CGFloat, orientation: UIImage.Orientation = .up) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { _ in }
        return UIImage(cgImage: image.cgImage!, scale: 1, orientation: orientation)
    }

    /// Wide photos shrink to 1200, small ones stay as they are, and sideways ones are turned.
    @Test func photoSizes() throws {
        let large = try #require(ImagePreparer.render(photo(2400, 1000)).flatMap(UIImage.init(data:)))
        #expect(large.size == CGSize(width: 1200, height: 500))
        let small = try #require(ImagePreparer.render(photo(300, 200)).flatMap(UIImage.init(data:)))
        #expect(small.size == CGSize(width: 300, height: 200))
        let turned = try #require(ImagePreparer.render(photo(300, 200, orientation: .right)).flatMap(UIImage.init(data:)))
        #expect(turned.size == CGSize(width: 200, height: 300) && turned.imageOrientation == .up)
    }

    /// Messages from the widget's page.
    @Test func turnstileMessages() {
        #expect(TurnstileEvent(message: ["event": "token", "token": "abc"]) == .token("abc"))
        #expect(TurnstileEvent(message: ["event": "token", "token": ""]) == nil)
        #expect(TurnstileEvent(message: ["event": "expired", "token": ""]) == .expired)
        #expect(TurnstileEvent(message: "junk") == nil)
    }

    /// The page carries the key and the action the server checks, and a hostile key cannot break out of it.
    @Test func turnstilePage() {
        let html = TurnstileWebView.html(siteKey: "0x4AAA\"</script>")
        #expect(html.contains("sitekey: \"0x4AAAscript\", action: \"register\""))
    }
}
