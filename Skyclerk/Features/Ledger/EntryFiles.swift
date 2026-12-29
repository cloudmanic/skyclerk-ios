//
// EntryFiles.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import PDFKit
import UIKit

/// The files of the entry in the editor: those it already has and those on their way to the server.
@MainActor
@Observable
final class EntryFiles {
    /// One file and how far it is.
    struct Item: Identifiable {
        let id: Int
        var name: String
        var isPDF: Bool
        /// The picture made on this device. A file from the server has a link instead.
        var preview: UIImage?
        var state: State
    }

    /// Where a file is.
    enum State: Equatable {
        case waiting
        /// Being sent; the share from 0 to 1. At 1 the server still works on it.
        case sending(Double)
        case saved(Attachment)
        /// Refused or lost, with the reason.
        case failed(String)
    }

    /// Reads a file the user picked. It runs when the file's turn comes, so ten photos are never in memory at once.
    typealias Load = @Sendable () async throws -> UploadFile
    /// Sends one file and reports the share sent so far.
    typealias Upload = @MainActor (UploadFile, @escaping @Sendable (Double) -> Void) async throws -> Attachment

    private(set) var items: [Item]

    @ObservationIgnored private var nextID = 1
    /// What has to be read and sent, by item.
    @ObservationIgnored private var queue: [(id: Int, load: Load, upload: Upload)] = []
    /// What did not arrive, kept for another try.
    @ObservationIgnored private var refused: [Int: UploadFile] = [:]
    @ObservationIgnored private var worker: Task<Void, Never>?

    /// Starts with the files of a saved entry.
    init(saved: [Attachment] = []) {
        items = []
        for file in saved { append(name: file.name, isPDF: file.isPDF, state: .saved(file)) }
    }

    /// The files the server has, in order.
    var attachments: [Attachment] {
        items.compactMap { if case let .saved(file) = $0.state { file } else { nil } }
    }

    /// Whether anything is still on its way.
    var isSending: Bool {
        items.contains { item in
            switch item.state {
            case .waiting, .sending: true
            case .saved, .failed: false
            }
        }
    }

    /// The files that did not arrive.
    var failures: [(name: String, reason: String)] {
        items.compactMap { if case let .failed(reason) = $0.state { ($0.name, reason) } else { nil } }
    }

    /// Adds a file and sends it after those before it, because the server wants them one at a time.
    func add(name: String, isPDF: Bool = false, load: @escaping Load, upload: @escaping Upload) {
        enqueue(append(name: name, isPDF: isPDF, state: .waiting), load, upload)
    }

    /// Tries a file that did not arrive once more.
    func retry(_ id: Int, upload: @escaping Upload) {
        guard let file = refused.removeValue(forKey: id) else { return }
        update(id) { $0.state = .waiting }
        enqueue(id, { file }, upload)
    }

    /// Whether another try makes sense: the file is still here and only did not arrive.
    func canRetry(_ id: Int) -> Bool { refused[id] != nil }

    /// Takes a file off the entry. One being sent is dropped when it arrives.
    func remove(_ id: Int) {
        queue.removeAll { $0.id == id }
        refused[id] = nil
        items.removeAll { $0.id == id }
    }

    /// Waits until every file has arrived or failed.
    func finish() async { while let worker { await worker.value } }

    /// Stops sending, for when the editor closes without saving.
    func cancel() {
        queue = []
        worker?.cancel()
    }

    /// Puts a file in the queue and works through it, unless that is already happening.
    private func enqueue(_ id: Int, _ load: @escaping Load, _ upload: @escaping Upload) {
        queue.append((id, load, upload))
        guard worker == nil else { return }
        worker = Task {
            while !queue.isEmpty {
                let next = queue.removeFirst()
                await send(next.id, load: next.load, upload: next.upload)
            }
            worker = nil
        }
    }

    /// Reads and sends one file.
    private func send(_ id: Int, load: Load, upload: Upload) async {
        var file: UploadFile?
        do {
            let read = try await load()
            file = read
            let picture = await Self.preview(of: read)
            update(id) {
                $0.name = read.name
                $0.isPDF = read.isPDF
                $0.preview = picture
                $0.state = .sending(0)
            }
            let saved = try await upload(read) { [weak self] share in
                Task { @MainActor in
                    // Reports can arrive late and out of order.
                    self?.update(id) { if case let .sending(old) = $0.state, share > old { $0.state = .sending(share) } }
                }
            }
            update(id) { $0.state = .saved(saved) }
        } catch {
            guard items.contains(where: { $0.id == id }) else { return }
            // Trying again only helps when the server did not turn the file down.
            if (error as? APIError) == .network { refused[id] = file }
            update(id) { $0.state = .failed(error.userMessage) }
        }
    }

    /// Adds an item and returns its id.
    @discardableResult
    private func append(name: String, isPDF: Bool, state: State) -> Int {
        defer { nextID += 1 }
        items.append(Item(id: nextID, name: name, isPDF: isPDF, state: state))
        return nextID
    }

    /// Changes an item that is still listed.
    private func update(_ id: Int, _ change: (inout Item) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
    }

    /// Draws a small picture of a file, off the main thread because photos and PDFs can be big.
    @concurrent
    private static func preview(of file: UploadFile) async -> UIImage? {
        let size = CGSize(width: 360, height: 360)
        if file.isPDF { return PDFDocument(data: file.data)?.page(at: 0)?.thumbnail(of: size, for: .cropBox) }
        guard let image = UIImage(data: file.data) else { return nil }
        let scale = max(size.width / max(1, image.size.width), size.height / max(1, image.size.height))
        guard scale < 1 else { return image }
        return image.preparingThumbnail(of: CGSize(width: image.size.width * scale, height: image.size.height * scale))
    }
}
