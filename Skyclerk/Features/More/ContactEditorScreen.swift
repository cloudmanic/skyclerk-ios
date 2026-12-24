//
// ContactEditorScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Adds a contact or edits one. A placeholder until the screen is built.
struct ContactEditorScreen: View {
    /// The contact to edit, or nil for one that does not exist yet.
    var contactID: Int?
    /// Called with the saved contact instead of leaving the screen, when another screen opened the editor to get one.
    var onSaved: ((Contact) -> Void)?

    var body: some View {
        Screen(contactID == nil ? "New contact" : "Contact", trailing: contactID.map { "#\($0)" }) {
            PlaceholderNote()
        }
    }
}
