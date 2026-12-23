//
// Locked.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import os

/// A value several threads can share safely.
final class Locked<Value: Sendable>: Sendable {
    private let lock: OSAllocatedUnfairLock<Value>

    /// Wraps a starting value.
    init(_ value: Value) { lock = OSAllocatedUnfairLock(initialState: value) }

    var value: Value {
        get { lock.withLock { $0 } }
        set { lock.withLock { $0 = newValue } }
    }

    /// Reads and changes the value in one step.
    func update<Result: Sendable>(_ change: @Sendable (inout Value) -> Result) -> Result {
        lock.withLock { change(&$0) }
    }
}
