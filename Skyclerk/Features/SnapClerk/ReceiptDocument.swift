//
// ReceiptDocument.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import PDFKit
import SwiftUI

/// A receipt's file, ready to show. A picture becomes a one-page PDF, so both kinds share one viewer with zoom.
@MainActor
final class ReceiptDocument {
    let pdf: PDFDocument
    /// The first page as a picture.
    let cover: UIImage

    var pageCount: Int { pdf.pageCount }

    /// Reads a PDF or a picture. Nil when it is neither.
    init?(data: Data) {
        if data.starts(with: Data("%PDF".utf8)) {
            guard let document = PDFDocument(data: data), let page = document.page(at: 0) else { return nil }
            let size = page.bounds(for: .cropBox).size
            guard size.width > 0, size.height > 0 else { return nil }
            pdf = document
            cover = page.thumbnail(of: CGSize(width: 1000, height: 1000 * size.height / size.width), for: .cropBox)
        } else {
            guard let image = UIImage(data: data), let page = PDFPage(image: image) else { return nil }
            pdf = PDFDocument()
            pdf.insert(page, at: 0)
            cover = image
        }
    }

    /// Downloads and reads a file.
    static func load(_ url: URL) async throws -> ReceiptDocument {
        guard let document = ReceiptDocument(data: try await download(url)) else { throw URLError(.cannotDecodeContentData) }
        return document
    }

    /// Downloads a file. An expired link answers with an error page, which must not pass for the file.
    static func download(_ url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: url)
        if let status = (response as? HTTPURLResponse)?.statusCode, status != 200 { throw URLError(.badServerResponse) }
        return data
    }
}

/// A receipt or a file over the whole screen, with keys to close it, to save it and to zoom beside the usual pinch.
struct ReceiptViewer: View {
    var document: ReceiptDocument
    /// The file on this device, when it can be saved or shared from here.
    var file: URL?
    @Environment(\.dismiss) private var dismiss
    @State private var zoom = ReceiptZoom()

    var body: some View {
        // The file has the room above the keys and is cut at its edges, so no zoom or scroll puts a page over them.
        VStack(spacing: 0) {
            ReceiptPages(document: document.pdf, zoom: zoom)
                .clipped()
                .accessibilityLabel(file == nil ? "Receipt, full size" : "File, full size")
            // A phone has no room for the word beside the icon, and a squeezed pill loses its letters.
            ViewThatFits(in: .horizontal) {
                keys(namesSave: true)
                keys(namesSave: false)
            }
            .padding(.horizontal, Metrics.gutter)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Theme.hero.ignoresSafeArea())
        }
        .background(Theme.hero.ignoresSafeArea())
        // The buttons stand on the dark field, so they need its light ink.
        .environment(\.surface, .hero)
        .accessibilityAction(.escape) { dismiss() }
    }

    /// The keys under the file: close, save when the file is on this device, and zoom.
    private func keys(namesSave: Bool) -> some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: { Label("Close", systemImage: "xmark") }
                .buttonStyle(.pill(.plain, size: .big, fills: false))
                .fixedSize()
                .accessibilityIdentifier("viewer-close")
            Spacer(minLength: 0)
            if let file {
                Group {
                    if namesSave {
                        ShareLink(item: file) { Label("Save", systemImage: "square.and.arrow.down") }
                            .buttonStyle(.pill(.plain, size: .big, fills: false))
                    } else {
                        ShareLink(item: file) { Image(systemName: "square.and.arrow.down").font(.system(size: 17, weight: .bold)) }
                            .buttonStyle(IconButtonStyle(variant: .plain, size: .big))
                    }
                }
                .fixedSize()
                .accessibilityLabel("Save")
                .accessibilityHint("Saves or shares the file")
                .accessibilityIdentifier("viewer-save")
            }
            IconButton("minus.magnifyingglass", label: "Zoom out", size: .big) { zoom.step(by: 1 / 1.5) }
            IconButton("plus.magnifyingglass", label: "Zoom in", size: .big) { zoom.step(by: 1.5) }
        }
    }
}

/// Lets the zoom keys reach the PDF view.
@MainActor
final class ReceiptZoom {
    fileprivate weak var view: PDFView?

    /// Zooms in or out, within the view's limits.
    func step(by factor: CGFloat) {
        guard let view else { return }
        view.scaleFactor = min(view.maxScaleFactor, max(view.minScaleFactor, view.scaleFactor * factor))
    }
}

/// The system's PDF view, fitted to the screen.
private struct ReceiptPages: UIViewRepresentable {
    var document: PDFDocument
    var zoom: ReceiptZoom

    /// Creates the view.
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.backgroundColor = .clear
        view.clipsToBounds = true
        view.pageShadowsEnabled = false
        view.autoScales = true
        view.document = document
        zoom.view = view
        return view
    }

    /// Nothing to update.
    func updateUIView(_ view: PDFView, context: Context) {}
}
