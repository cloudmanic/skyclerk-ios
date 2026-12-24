//
// SupportScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Writing to support, and the help pages.
struct SupportScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @State private var form = SupportForm()
    @State private var challenge = TurnstileChallenge()
    @State private var showsProblems = false
    /// Why the last try did not get through.
    @State private var refusal: String?

    var body: some View {
        Screen("Help & support", width: .wide) {
            Columns {
                VStack(alignment: .leading, spacing: 14) {
                    if let refusal { refused(refusal) }
                    PaperCard {
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("What can we help with?").type(Typography.cardTitle).foregroundStyle(Theme.ink)
                                Text("We answer by email.").type(Typography.small).foregroundStyle(Theme.mute)
                            }
                            NoteField("Message", text: $form.message, prompt: "What happened, and what did you expect?")
                            if let problem = problem(.message) { Text(problem).type(Typography.meta).foregroundStyle(Theme.red) }
                            TextEntryField("Your name", text: $form.name, kind: .name, problem: problem(.name))
                            TextEntryField("Email", text: $form.email, kind: .email, problem: problem(.email))
                            TextEntryField("Phone (optional)", text: $form.phone)
                            TurnstileView(challenge: challenge)
                        }
                    }
                }
                GroupCard("Other ways") {
                    NavRow("Help center", subtitle: "Guides and common questions", icon: "book") { openURL(AppConfig.Links.helpCenter) }
                    NavRow("Email us", subtitle: SupportForm.address, icon: "envelope") { openURL(form.mailLink) }
                    NavRow("Terms of service", icon: "doc.text") { openURL(AppConfig.Links.termsOfService) }
                    NavRow("Privacy policy", icon: "hand.raised") { openURL(AppConfig.Links.privacyPolicy) }
                }
            }
        } bottom: {
            SubmitKey("Send message") { await send() }
        }
        .onChange(of: app.user, initial: true) { _, user in form.prefill(user) }
    }

    /// The server's reason, with the way around it.
    private func refused(_ message: String) -> some View {
        NoteCard {
            VStack(alignment: .leading, spacing: 10) {
                Stamp("Not sent", .red)
                Text(message).type(Typography.body).foregroundStyle(Theme.ink)
                Text("Your message is still here. You can also send it as an email.").type(Typography.small).foregroundStyle(Theme.mute)
                Button { openURL(form.mailLink) } label: { Label("Send as email", systemImage: "envelope") }.buttonStyle(.key(.plain))
                    .accessibilityIdentifier("send-as-email")
            }
        }
    }

    /// The problem under a field, once sending has been tried.
    private func problem(_ field: SupportForm.Field) -> String? { showsProblems ? form.problem(field) : nil }

    /// Sends the message. The typed text stays until it got through.
    private func send() async {
        showsProblems = true
        guard form.isValid else { return Haptics.warning() }
        guard let token = challenge.token else {
            refusal = challenge.problem
            return Haptics.warning()
        }
        do {
            try await app.api.contactSupport(name: form.name.trimmed, email: form.email.trimmed, phone: form.phone.trimmed,
                                             message: form.message.trimmed, turnstileToken: token)
        } catch {
            Haptics.warning()
            refusal = error.userMessage
            return challenge.reset()
        }
        challenge.reset()
        refusal = nil
        showsProblems = false
        form.message = ""
        Haptics.success()
        await app.overlays.message("Message sent", "Thank you. We will answer by email.")
    }
}
