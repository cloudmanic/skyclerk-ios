//
// ReceiptStore.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation
import UIKit

/// The Snap!Clerk list and the uploads feeding it.
@MainActor
@Observable
final class ReceiptStore {
    private(set) var receipts: [Receipt] = []
    private(set) var isLastPage = false
    private(set) var hasLoaded = false
    /// How many receipts were sent this month, or nil while that is not known.
    private(set) var usage: Int?
    /// Why the last reload failed, or nil when it worked.
    private(set) var errorMessage: String?

    /// Whether to show the "Load More..." button.
    var canLoadMore: Bool { !isLastPage && !receipts.isEmpty }

    @ObservationIgnored private var page = 1
    @ObservationIgnored private var isLoadingMore = false
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var nextLocalID = -1
    /// Rows for uploads still running. A reload must not make them vanish.
    @ObservationIgnored private var uploading: [Receipt] = []
    @ObservationIgnored private let api: SkyclerkAPI

    /// Creates an empty store.
    init(api: SkyclerkAPI) { self.api = api }

    /// Loads the first page and the usage again. Failures keep what is on screen.
    func reload() async {
        generation += 1
        let current = generation
        async let count = try? api.receiptUsage()
        do {
            let first = try await api.receipts(page: 1)
            let newUsage = await count
            guard current == generation else { return }
            receipts = uploading + first.items
            isLastPage = first.isLastPage
            page = 1
            hasLoaded = true
            errorMessage = nil
            if let newUsage { usage = newUsage.count }
        } catch {
            guard current == generation, !(error is CancellationError) else { return }
            errorMessage = error.userMessage
        }
    }

    /// Appends the next page. Ignores taps while one is loading.
    func loadMore() async {
        guard canLoadMore, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let current = generation
        guard let next = try? await api.receipts(page: page + 1), current == generation else { return }
        page += 1
        let known = Set(receipts.map(\.id))
        receipts += next.items.filter { !known.contains($0.id) }
        isLastPage = next.isLastPage
    }

    /// Shows the receipt as "Uploading..." right away, sends it, then loads the real row.
    /// Asks iOS for extra time so leaving the app does not cut the upload off.
    func submit(_ upload: ReceiptUpload) async throws {
        let row = Receipt(id: nextLocalID, createdAt: Date(), status: "Pending", contact: "Uploading...",
                          category: upload.category, localImage: upload.file.isPDF ? nil : upload.file.data)
        nextLocalID -= 1
        uploading.insert(row, at: 0)
        receipts.insert(row, at: 0)

        let background = BackgroundTime(name: "Receipt upload")
        defer { background.end() }
        let result: Result<Receipt, any Error>
        do {
            result = .success(try await api.createReceipt(upload))
        } catch {
            result = .failure(error)
        }
        uploading.removeAll { $0.id == row.id }
        receipts.removeAll { $0.id == row.id }
        await reload()
        _ = try result.get()
    }

    /// Forgets everything, for a sign-out or an account switch.
    func reset() {
        generation += 1
        receipts = []
        uploading = []
        isLastPage = false
        hasLoaded = false
        usage = nil
        errorMessage = nil
        page = 1
    }
}

/// Time iOS grants to finish work after the user leaves the app.
@MainActor
private final class BackgroundTime {
    private var id = UIBackgroundTaskIdentifier.invalid

    /// Asks for the time. iOS stops the app if it is not given back when it runs out.
    init(name: String) {
        id = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            MainActor.assumeIsolated { self?.end() }
        }
    }

    /// Gives the time back.
    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}
