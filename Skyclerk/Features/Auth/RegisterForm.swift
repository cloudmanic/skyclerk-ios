//
// RegisterForm.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What the user typed on the register screen, and what is wrong with it.
struct RegisterForm: Equatable {
    var name = ""
    var email = ""
    var password = ""
    var confirmation = ""

    /// The first problem worth an alert. Empty passwords are left to the server, whose message explains its rules.
    var problem: String? {
        if name.isEmpty { return "Please provide a name." }
        if email.isEmpty { return "Please provide an email." }
        if password != confirmation { return "Your passwords do not match." }
        return nil
    }
}
