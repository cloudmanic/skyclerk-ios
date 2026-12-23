//
// CredentialField.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A captioned field on the login and register screens. Like the hybrid's, none of them capitalizes or corrects.
struct CredentialField: View {
    /// What is typed, which decides the keyboard and masking.
    enum Kind {
        case name
        case email
        case password
    }

    var label: String
    @Binding var text: String
    var kind: Kind

    var body: some View {
        FormField(label: label) {
            FormTextField(label: label, text: $text, isSecure: kind == .password)
                .keyboardType(kind == .email ? .emailAddress : .default)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }
}
