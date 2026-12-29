//
// DemoFiles.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import UIKit

/// Makes the sample attachments. They are files on disk, so the app can load their links without a network.
enum DemoFiles {
    /// The folder for this run of the app.
    private static let folder: URL = {
        let url = FileManager.default.temporaryDirectory.appending(path: "demo-files-\(ProcessInfo.processInfo.processIdentifier)")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    /// Stores data under an id and returns its link.
    static func store(_ data: Data, id: Int, name: String) -> URL {
        let url = folder.appending(path: "\(id)-\(name.replacing("/", with: "-"))")
        try? data.write(to: url)
        return url
    }

    /// Draws a paper receipt or invoice, as a PDF or a JPEG depending on the name.
    static func draw(name: String, title: String, lines: [String]) -> Data {
        let size = CGSize(width: 600, height: 800)
        if name.hasSuffix(".pdf") {
            return UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: size)).pdfData { context in
                context.beginPage()
                paint(title: title, lines: lines, size: size, table: .white)
            }
        }
        return picture(size) { paint(title: title, lines: lines, size: size, table: UIColor(white: 0.72, alpha: 1)) }
    }

    /// Draws the small picture the server makes of a file.
    static func thumbnail(title: String, lines: [String]) -> Data {
        let size = CGSize(width: 600, height: 600)
        return picture(size) { paint(title: title, lines: lines, size: size, table: UIColor(white: 0.72, alpha: 1)) }
    }

    /// Renders a drawing as a JPEG at its own size, whatever the screen's scale.
    private static func picture(_ size: CGSize, _ drawing: () -> Void) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.8) { _ in drawing() }
    }

    /// Paints a sheet of paper on a table.
    private static func paint(title: String, lines: [String], size: CGSize, table: UIColor) {
        table.setFill()
        UIRectFill(CGRect(origin: .zero, size: size))
        UIColor.white.setFill()
        UIRectFill(CGRect(x: 90, y: 40, width: size.width - 180, height: size.height - 80))
        (title as NSString).draw(at: CGPoint(x: 120, y: 80), withAttributes: [
            .font: UIFont.boldSystemFont(ofSize: 30), .foregroundColor: UIColor.black])
        for (index, line) in lines.enumerated() {
            (line as NSString).draw(at: CGPoint(x: 120, y: 160 + CGFloat(index) * 44), withAttributes: [
                .font: UIFont.monospacedSystemFont(ofSize: 22, weight: .regular), .foregroundColor: UIColor.darkGray])
        }
    }
}
#endif
