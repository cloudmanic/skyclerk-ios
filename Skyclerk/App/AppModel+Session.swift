//
// AppModel+Session.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Signing in and out, and what happens when the app opens, returns or loses its session.
extension AppModel {
    /// Signs in and opens the app. Nothing is saved unless the accounts load too, so a half-finished
    /// login can not leave the app signed in without an account.
    func logIn(email: String, password: String) async throws {
        let login = try await api.client.send(.login(email: email, password: password, clientID: AppConfig.clientID))
        session.start(token: login.accessToken, userID: login.userID, email: email, accountID: nil)
        do {
            let user = try await api.me()
            guard let first = user.accounts.starredFirst.first else { throw APIError.noActiveAccount }
            session.select(accountID: first.id)
            setUser(user)
        } catch {
            session.clear()
            throw error
        }
        openHome()
    }

    /// Creates a user with their first account, signs in and opens the app.
    /// Security-check tokens work once, so reset the challenge when this throws.
    func register(firstName first: String, lastName last: String, email: String, password: String, company: String = "",
                  turnstileToken: String) async throws {
        let answer = try await api.register(firstName: first, lastName: last, email: email, password: password,
                                            company: company, turnstileToken: turnstileToken)
        session.start(token: answer.accessToken, userID: answer.userID, email: email, accountID: answer.accountID)
        api.tracker.identify(userID: answer.userID, firstName: first, lastName: last, email: email)
        // Mixpanel needs a moment to create the profile before the first event.
        Task { [api] in
            try? await Task.sleep(for: .seconds(1))
            api.track(.register)
        }
        openHome()
    }

    /// Signs out and shows the intro.
    func logOut() { endSession(path: []) }

    /// Signs out because the server no longer accepts the token, and shows the login screen.
    func sessionExpired() { endSession(path: [.login]) }

    /// Clears a leftover session. The login and register screens call this when they open. SwiftUI can report them as
    /// opening again while they slide away after a sign-in, and that must not end the session that just began.
    func forgetSession() {
        guard router.flow == .signedOut else { return }
        session.clear()
        clearSessionState()
    }

    /// Starts the background work. Called whenever the app becomes active, including at launch.
    func becameActive() {
        purchases.start()
        ping.start { [weak self] verdict in self?.handle(verdict) }
        guard router.flow == .home else { return }
        Task { await refresh() }
    }

    /// Stops pinging while nobody is looking.
    func enteredBackground() { ping.stop() }

    /// Acts on a ping. The paywall and the signed-out screens are left alone.
    func handle(_ verdict: PingMonitor.Verdict) {
        guard router.flow == .home, router.path.last != .paywall else { return }
        switch verdict {
        case .ok: break
        case .paymentRequired: Task { await showPaywallIfItHelps() }
        case .signedOut: sessionExpired()
        }
    }

    /// Forces the paywall, but only on an account that can pay through the App Store. Anyone who pays another way
    /// could not get past it, so they keep the app.
    private func showPaywallIfItHelps() async {
        let accountID = session.accountID
        guard let billing = try? await api.billing(), billing.processor == .none, session.accountID == accountID,
              router.flow == .home, router.path.last != .paywall else { return }
        router.show(.paywall)
    }

    /// Opens the app on a fresh Dashboard and loads it.
    private func openHome() {
        clearStores()
        router.show(.home)
        Haptics.success()
        Task { await refresh() }
    }

    /// Clears everything the user could see before the next one signs in.
    private func endSession(path: [Route]) {
        overlays.dismissAll()
        session.clear()
        clearSessionState()
        router.show(.signedOut, path: path)
    }

    /// Drops the user and all loaded data.
    private func clearSessionState() {
        setUser(nil)
        starChanges = StarChanges()
        clearStores()
    }

    /// Drops loaded data.
    private func clearStores() {
        discardDraft()
        isSwitchingAccount = false
        ledger.reset()
        receipts.reset()
    }
}
