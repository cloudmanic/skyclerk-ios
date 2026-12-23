//
// ContactPickerView.swift
//
// Created on 2026-02-25.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A searchable contact picker modal presented as a sheet from LedgerModifyView.
/// Displays a dark-themed list of contacts that can be filtered by typing in the
/// search bar. Tapping a contact row selects it and dismisses the sheet.
/// The styling matches the app's dark card aesthetic with #232323 background,
/// #2a2a2a row backgrounds, white text, and white search input field.
struct ContactPickerView: View {
    /// The full list of contacts to display and search through.
    /// Passed in from the parent view (LedgerModifyView) which already loads them from the API.
    let contacts: [Contact]

    /// Callback closure invoked when the user selects a contact.
    /// Passes the selected Contact object back to the parent view.
    let onSelect: (Contact) -> Void

    /// Dismiss action to close this sheet when the user cancels.
    @Environment(\.dismiss) private var dismiss

    /// The search text entered by the user to filter the contacts list.
    /// Filtering is case-insensitive on the contact's displayName.
    @State private var searchText: String = ""

    // MARK: - Colors

    /// Modal background color (#232323).
    private let bgColor = Color(hex: "232323")

    /// Row background color (#2a2a2a).
    private let rowBgColor = Color(hex: "2a2a2a")

    /// Label text color (#bcbcbc) for the title and helper text.
    private let labelColor = Color(hex: "bcbcbc")

    // MARK: - Computed Properties

    /// Returns the contacts filtered by the search text.
    /// When the search text is empty, all contacts are returned.
    /// Otherwise, contacts are filtered by a case-insensitive match on displayName.
    private var filteredContacts: [Contact] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return contacts
        }
        return contacts.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    // MARK: - Body

    /// The main view body. Renders a dark modal with a centered title,
    /// a white search input field, a scrollable list of contact rows,
    /// and a cancel button at the bottom.
    var body: some View {
        VStack(spacing: 0) {
            // Title bar
            titleSection

            // Search input field
            searchField
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 12)

            // Scrollable contact list
            contactList
                .padding(.horizontal, 16)

            Spacer()

            // Cancel button at the bottom
            cancelButton
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
        .background(bgColor.ignoresSafeArea())
    }

    // MARK: - Title Section

    /// Centered "Select Contact" title matching the app's form title style.
    /// Uses 16px semibold text in the label gray color (#bcbcbc).
    private var titleSection: some View {
        Text("Select Contact")
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(labelColor)
            .frame(maxWidth: .infinity)
            .padding(.top, 20)
            .padding(.bottom, 4)
    }

    // MARK: - Search Field

    /// A white-background text field for filtering contacts by name.
    /// Matches the app's standard input field style: white background,
    /// 42px height, 5px corner radius, 8px horizontal padding, black text.
    private var searchField: some View {
        TextField("Search contacts...", text: $searchText)
            .font(.system(size: 16))
            .foregroundColor(.black)
            .padding(.horizontal, 8)
            .frame(height: 42)
            .background(Color.white)
            .cornerRadius(5)
            .autocorrectionDisabled()
    }

    // MARK: - Contact List

    /// A scrollable list of contact rows filtered by the search text.
    /// Each row has a #2a2a2a background, white 16px text, 5px corner radius,
    /// and 5px spacing between rows. Tapping a row selects the contact,
    /// fires the onSelect callback, and dismisses the sheet.
    private var contactList: some View {
        ScrollView {
            LazyVStack(spacing: 5) {
                ForEach(filteredContacts) { contact in
                    Button {
                        onSelect(contact)
                        dismiss()
                    } label: {
                        contactRow(contact: contact)
                    }
                }
            }
        }
    }

    /// Builds a single contact row matching the app's dark list row style.
    /// Shows the contact's display name in white 16px text on a #2a2a2a background
    /// with 16px horizontal padding, 12px vertical padding, and 5px corner radius.
    ///
    /// - Parameter contact: The Contact to display in this row.
    /// - Returns: A styled row view for the contact.
    private func contactRow(contact: Contact) -> some View {
        HStack {
            Text(contact.displayName)
                .font(.system(size: 16))
                .foregroundColor(.white)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(rowBgColor)
        .cornerRadius(5)
    }

    // MARK: - Cancel Button

    /// A full-width cancel button at the bottom of the modal.
    /// Styled as a subtle dark button matching the app's aesthetic.
    /// Dismisses the sheet without selecting any contact.
    private var cancelButton: some View {
        Button {
            dismiss()
        } label: {
            Text("Cancel")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(labelColor)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(rowBgColor)
                .cornerRadius(5)
        }
    }
}

#Preview {
    ContactPickerView(
        contacts: [
            Contact(Id: 1, Name: "Acme Corp"),
            Contact(Id: 2, Name: "John Doe"),
            Contact(Id: 3, FirstName: "Jane", LastName: "Smith"),
        ]
    ) { contact in
        print("Selected: \(contact.displayName)")
    }
}
