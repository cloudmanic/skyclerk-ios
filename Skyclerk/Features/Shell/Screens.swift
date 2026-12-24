//
// Screens.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Which screen each place, route and sheet shows. The only file that knows them all.

extension Place {
    /// The first screen of a place.
    @MainActor @ViewBuilder var screen: some View {
        switch self {
        case .dashboard: DashboardScreen()
        case .ledger: LedgerScreen()
        case .snapClerk: SnapClerkScreen()
        case .more: MoreScreen()
        }
    }
}

extension Route {
    /// The screen for a route.
    @MainActor @ViewBuilder var screen: some View {
        switch self {
        case .reports: ReportsScreen()
        case .incomeStatement: IncomeStatementScreen()
        case .activity: ActivityScreen()
        case let .entry(id): EntryDetailScreen(entryID: id)
        case let .receipt(id): ReceiptScreen(receiptID: id)
        case .profile: ProfileScreen()
        case .password: PasswordScreen()
        case .accountSettings: AccountSettingsScreen()
        case .users: UsersScreen()
        case .contacts: ContactsScreen()
        case let .contact(id): ContactEditorScreen(contactID: id)
        case .newContact: ContactEditorScreen(contactID: nil)
        case .categoriesAndLabels: CategoriesLabelsScreen()
        case .billing: BillingScreen()
        case .support: SupportScreen()
        case .paywall: PaywallScreen()
        case .login: LoginScreen()
        case .register: RegisterScreen()
        case .forgotPassword: ForgotPasswordScreen()
        }
    }
}

extension Sheet {
    /// The content of a sheet.
    @MainActor @ViewBuilder var screen: some View {
        switch self {
        case .addChooser: AddChooser()
        case let .entryEditor(mode): EntryEditorScreen(mode: mode)
        case .snapReceipt: SnapReceiptScreen()
        case .ledgerFilter: LedgerFilterScreen()
        }
    }
}

/// The body of a screen that has not been built yet.
struct PlaceholderNote: View {
    var text: String

    /// Creates the note.
    init(_ text: String = "This screen is on its way.") { self.text = text }

    var body: some View {
        NoteCard {
            VStack(alignment: .leading, spacing: 10) {
                Stamp("Coming soon", .blue)
                Text(text).type(Typography.body).foregroundStyle(Theme.ink)
            }
        }
    }
}
