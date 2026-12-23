//
// HomeTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

@MainActor
struct HomeTests {
    /// The header row waits for the accounts, then depends on how many there are.
    @Test func headerMode() async {
        let app = Make.app(Make.server())
        #expect(app.home.headerMode == .hidden)
        await app.refreshHome()
        #expect(app.home.headerMode == .account)
    }

    /// While an account switch loads, the empty lists must not be taken for an account without entries.
    @Test func accountSwitchIsMarked() async {
        let transport = StubTransport { _ in
            try await Task.sleep(for: .milliseconds(200))
            return .init(body: "[]")
        }
        let app = Make.app(transport)
        let change = Task { await app.switchAccount(to: 8) }
        #expect(await Make.eventually { app.home.isSwitchingAccount })
        await change.value
        #expect(!app.home.isSwitchingAccount)
    }

    /// Only letting go far enough down refreshes, once, and the strip waits for the finger to leave.
    @Test func pullToRefresh() async {
        let pull = PullState()
        var runs = 0
        pull.drop = PullState.trigger - 1
        pull.released { runs += 1 }
        #expect(pull.phase == .idle)

        pull.drop = PullState.trigger
        pull.isDragging = true
        pull.released { runs += 1 }
        pull.refresh { runs += 1 }
        #expect(pull.phase == .refreshing && !pull.holdsOpen)
        pull.isDragging = false
        #expect(pull.holdsOpen)
        #expect(await Make.eventually { runs == 1 })
    }
}
