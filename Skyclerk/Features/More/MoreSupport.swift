//
// MoreSupport.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A message to support while it is being written.
struct SupportForm: Equatable {
    /// The fields that have to be filled in.
    enum Field { case name, email, message }

    /// The address behind the form, for when the form does not get through.
    static let address = "help@skyclerk.com"

    var name = ""
    var email = ""
    var phone = ""
    var message = ""

    /// Fills in what is known about the signed-in user and keeps what was typed.
    mutating func prefill(_ user: User?) {
        guard let user else { return }
        if name.isEmpty { name = [user.firstName, user.lastName].filter { !$0.isEmpty }.joined(separator: " ") }
        if email.isEmpty { email = user.email }
    }

    /// What is wrong with a field, or nil.
    func problem(_ field: Field) -> String? {
        switch field {
        case .name: name.trimmed.isEmpty ? "Please enter your name." : nil
        case .email: FormCheck.isEmail(email.trimmed) ? nil : "Please enter a valid email address."
        case .message: message.trimmed.isEmpty ? "Please write a message first." : nil
        }
    }

    var isValid: Bool { [.name, .email, .message].allSatisfy { problem($0) == nil } }

    /// An email to support with the message already in it, so nothing has to be typed twice.
    var mailLink: URL {
        var link = URLComponents()
        link.scheme = "mailto"
        link.path = Self.address
        link.queryItems = [URLQueryItem(name: "subject", value: "Help with Skyclerk")]
        if !message.trimmed.isEmpty { link.queryItems?.append(URLQueryItem(name: "body", value: message.trimmed)) }
        return link.url!
    }
}
