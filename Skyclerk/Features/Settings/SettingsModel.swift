//
// SettingsModel.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// What the Settings tab shows and what its rows do.
@MainActor
@Observable
final class SettingsModel {
    /// Nil until loaded. The subscription row stays hidden until then, as its text depends on it.
    private(set) var billing: Billing?

    @ObservationIgnored private let app: AppModel

    /// Creates the state for one visit to the tab.
    init(app: AppModel) { self.app = app }

    /// Loads the user, whose accounts carry their names, and the subscription. A failure leaves what is there.
    func load() async {
        async let billing = try? app.api.billing()
        let token = app.session.token
        if let user = try? await app.api.me(), app.session.token == token { app.setUser(user) }
        if let loaded = await billing { self.billing = loaded }
    }

    /// Asks for the user's name and email and saves them.
    func editProfile() async {
        let user = app.user
        guard let texts = await app.overlays.prompt("User Profile", fields: [
            AlertField(placeholder: "First Name", text: user?.firstName ?? ""),
            AlertField(placeholder: "Last Name", text: user?.lastName ?? ""),
            AlertField(placeholder: "Email", text: user?.email ?? "", style: .email),
        ], confirm: "Update") else { return }
        for (text, name) in zip(texts, ["First name", "Last name", "Email"]) where text.isEmpty {
            return await fail("\(name) field is required.")
        }
        await perform(success: "Your profile has been updated.") {
            try await app.api.updateProfile(firstName: texts[0], lastName: texts[1], email: texts[2])
            guard var user = app.user else { return }
            (user.firstName, user.lastName, user.email) = (texts[0], texts[1], texts[2])
            app.setUser(user)
        }
    }

    /// Asks for a new account name and saves it.
    func renameAccount() async {
        let field = AlertField(placeholder: "Account Name", text: app.activeAccount?.name ?? "")
        guard let name = await app.overlays.prompt("Account Name", fields: [field], confirm: "Update")?.first else { return }
        guard !name.isEmpty else { return await fail("Please fill out all fields.") }
        await perform(success: "Your account name has been updated.") {
            app.accountRenamed(try await app.api.renameAccount(to: name))
        }
    }

    /// Asks for the current and the new password and changes it.
    func changePassword() async {
        let fields = ["Current Password", "Password", "Password Confirm"].map { AlertField(placeholder: $0, style: .password) }
        guard let texts = await app.overlays.prompt("Change Password", fields: fields, confirm: "Update") else { return }
        guard !texts.contains("") else { return await fail("Please fill out all fields.") }
        guard texts[1] == texts[2] else { return await fail("Passwords did not match.") }
        await perform(success: "Your password was successfully updated.") {
            try await app.api.changePassword(current: texts[0], new: texts[1], confirm: texts[2])
        }
    }

    /// Explains where a subscription bought on the website is managed. Returns whether to go there.
    func offersWebBilling() async -> Bool {
        await app.overlays.confirm(
            "Subscription Via Website",
            "It seems you have upgraded your account via our website. Please visit https://app.skyclerk.com to manage your subscription.",
            cancel: "Cancel", confirm: "Go to app.skyclerk.com")
    }

    /// Deletes the active account after a warning. Signs out even if other accounts remain, as the hybrid does.
    func closeAccount() async {
        guard await app.overlays.confirm(
            "Close Down Account",
            "Are you sure you want to close down your account? ALL YOUR DATA WILL BE LOST FOREVER.",
            cancel: "No, just joking.", confirm: "Yes, I am sure.") else { return }
        do {
            try await app.api.deleteAccount()
        } catch {
            return await fail(error.userMessage)
        }
        // First, because signing out closes every open alert.
        app.logOut()
        await app.overlays.message("Success!", "Your account was successfully deleted.")
    }

    /// Runs a change and says how it went.
    private func perform(success: String, _ change: () async throws -> Void) async {
        do {
            try await change()
        } catch {
            return await fail(error.userMessage)
        }
        await app.overlays.message("Success!", success)
    }

    /// Shows an error.
    private func fail(_ message: String) async { await app.overlays.message("Oops!", message) }
}
