//
// AccountSettingsScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The account's name, currency and owner, adding another one, and clearing or closing it. For the owner only.
struct AccountSettingsScreen: View {
    /// The screens that open in place of the settings.
    private enum Step { case clear, close }

    @Environment(AppModel.self) private var app
    @State private var step: Step?

    var body: some View {
        Group {
            if let account = app.activeAccount, app.isAccountOwner {
                switch step {
                case .clear: ClearAccountStep { step = nil }.step { step = nil }
                case .close: CloseAccountStep().step { step = nil }
                case nil: AccountSettingsForm(account: account, onClear: { step = .clear }, onClose: { step = .close })
                }
            } else {
                Screen("Account settings") {
                    if app.user == nil {
                        LoadingState("Loading the account…").task { await app.refresh() }
                    } else {
                        EmptyState(icon: "lock", title: "For the owner only", message: "The owner of this account can change its name, currency and billing.")
                    }
                }
            }
        }
        // Another account must not inherit what was typed for this one.
        .id(app.session.accountID)
        .onChange(of: app.session.accountID) { step = nil }
    }
}

/// The settings themselves.
private struct AccountSettingsForm: View {
    var account: Account
    var onClear: () -> Void
    var onClose: () -> Void

    @Environment(AppModel.self) private var app
    @State private var form: AccountForm
    @State private var showsProblems = false
    @State private var people = AccountLoader<[User]>()

    /// Starts with what is saved.
    init(account: Account, onClear: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.account = account
        self.onClear = onClear
        self.onClose = onClose
        _form = State(initialValue: AccountForm(account))
    }

    var body: some View {
        Screen("Account settings", width: .wide) {
            Columns {
                PaperCard {
                    VStack(alignment: .leading, spacing: 14) {
                        TextEntryField("Business name", text: $form.name, kind: .name, problem: showsProblems ? AccountName.problem(form.name) : nil)
                        PickerRow("Currency", value: form.currencyName) { Task { await pickCurrency() } }
                        HStack(spacing: 10) {
                            Text("Amounts look like").type(Typography.small).foregroundStyle(Theme.mute)
                            Spacer(minLength: 4)
                            MoneyText(Decimal(string: "1234.56")!, sign: .none, tone: .inherit).foregroundStyle(Theme.ink)
                                .environment(\.moneyAccount, form.applied(to: account))
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("currency-sample")
                    }
                }
                VStack(spacing: 14) {
                    owner
                    GroupCard("Another business?") {
                        AddRow("Add account") { await app.addAccount() }
                    }
                    danger
                }
            }
        } bottom: {
            SubmitKey("Save changes") { await save() }
                .disabled(!form.differs(from: account))
        }
        .task(id: app.booksVersion) { await loadPeople() }
    }

    /// Who owns the account, with the key to hand it over.
    private var owner: some View {
        GroupCard("Owner") {
            LoadedContent(people, loading: "Loading the owner…", retry: loadPeople) { people in
                let person = people.first { $0.id == account.ownerID } ?? app.user
                ListRow(person?.listName ?? "You", subtitle: person?.email) {
                    Avatar(name: person?.listName ?? "")
                } trailing: {
                    Button("Hand over") { Task { await app.handOver(among: people) } }.buttonStyle(.key(.plain, size: .small))
                }
            }
        }
    }

    /// What cannot be taken back, set apart at the end.
    private var danger: some View {
        GroupCard("Danger zone") {
            Glyph("exclamationmark.triangle.fill", size: 14).foregroundStyle(Theme.red)
        } content: {
            NavRow("Clear account", subtitle: "Deletes the books and keeps the account", icon: "eraser", action: onClear)
            NavRow("Close account", subtitle: "Deletes the books and the account", icon: "trash", action: onClose)
        }
    }

    /// Loads the people the owner can be.
    private func loadPeople() async { await people.load(app) { try await app.api.users() } }

    /// Offers the currencies.
    private func pickCurrency() async {
        let options = Currency.all.map { PickerOption(value: $0, label: $0.name, detail: $0.code) }
        guard let choice = await app.overlays.pickOne("Currency", options: options, selected: Currency.named(form.currency)) else { return }
        form.choose(choice)
    }

    /// Saves the name and the currency.
    private func save() async {
        showsProblems = true
        guard AccountName.problem(form.name) == nil else { return Haptics.warning() }
        guard await app.succeeds({ try await form.save(app) }) else { return }
        if let saved = app.activeAccount { form = AccountForm(saved) }
        Haptics.success()
        app.overlays.toast("Your account has been updated.")
    }
}

/// Explains clearing and asks for a tick before the key works.
private struct ClearAccountStep: View {
    var onDone: () -> Void
    @Environment(AppModel.self) private var app
    @State private var isSure = false

    var body: some View {
        Screen("Clear account", width: .form) {
            NoteCard {
                VStack(alignment: .leading, spacing: 10) {
                    Stamp("No way back", .red)
                    Text("This empties \(app.activeAccount?.name ?? "the account"): every entry, receipt, contact, category and label. You start over with the standard categories.")
                        .type(Typography.body).foregroundStyle(Theme.ink)
                }
            }
            PaperCard {
                CheckboxRow("I understand that all data in this account will be deleted forever.", isOn: $isSure)
                    .accessibilityIdentifier("sure")
            }
        } bottom: {
            SubmitKey("Clear account", variant: .danger) { if await app.clearAccountAfterAsking() { onDone() } }
                .disabled(!isSure)
        }
    }
}

/// Explains closing and asks for two ticks before the key works.
private struct CloseAccountStep: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @State private var isSure = false
    @State private var knowsRefunds = false
    @State private var billing = AccountLoader<Billing>()

    private static let refundPolicy = URL(string: "https://skyclerk.com/refunds")!

    var body: some View {
        Screen("Close account", width: .form) {
            Text("We are sorry to see you go.").type(Typography.headline).foregroundStyle(Theme.ink).textInset()
            NoteCard {
                VStack(alignment: .leading, spacing: 10) {
                    Stamp("No way back", .red)
                    Text("This deletes \(app.activeAccount?.name ?? "the account") with everything in it, for everyone who uses it.")
                        .type(Typography.body).foregroundStyle(Theme.ink)
                    if let payment {
                        Text(payment).type(Typography.body).foregroundStyle(Theme.ink).accessibilityIdentifier("payment-note")
                    }
                }
            }
            PaperCard {
                VStack(alignment: .leading, spacing: 10) {
                    CheckboxRow("I acknowledge that my information will be immediately and permanently deleted.", isOn: $isSure)
                        .accessibilityIdentifier("sure")
                    CheckboxRow("I am familiar with the refund policy.", isOn: $knowsRefunds)
                        .accessibilityIdentifier("knows-refunds")
                    Button("Read the refund policy") { openURL(Self.refundPolicy) }.buttonStyle(.link).padding(.leading, 38)
                }
            }
        } bottom: {
            SubmitKey("Close account", variant: .danger) { await app.closeAccountAfterAsking() }
                .disabled(!isSure || !knowsRefunds)
        }
        .task { await billing.load(app) { try await app.api.billing() } }
    }

    /// What happens to the subscription, once it is known.
    private var payment: String? {
        billing.value.flatMap { BillingSummary($0).closingNote(hasOtherAccounts: app.hasSeveralAccounts) }
    }
}
