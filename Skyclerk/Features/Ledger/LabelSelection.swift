//
// LabelSelection.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The labels ticked on the Labels screen. A copy of the entry's labels, so cancelling leaves the entry alone.
struct LabelSelection: Equatable {
    private(set) var labels: [LedgerLabel]

    /// Whether a label is ticked. Compared by id, since a label can be renamed on the web meanwhile.
    func contains(_ label: LedgerLabel) -> Bool { labels.contains { $0.id == label.id } }

    /// Ticks or unticks a label.
    mutating func toggle(_ label: LedgerLabel) {
        if contains(label) {
            labels.removeAll { $0.id == label.id }
        } else {
            labels.append(label)
        }
    }

    /// Ticks a label that was just created. The server answers with the existing one when the name is taken.
    mutating func add(_ label: LedgerLabel) {
        if !contains(label) { labels.append(label) }
    }
}
