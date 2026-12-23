//
// APIError.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Everything that can go wrong with an API call, in a form screens can show.
enum APIError: Error, Equatable {
    /// The server refused the request. `message` comes from `{"error": …}`, `fields` from `{"errors": {…}}`.
    case server(status: Int, message: String?, fields: [String: String])
    /// The server could not be reached.
    case network
    /// The server answered with something the app cannot read.
    case invalidResponse
    /// An account-scoped call was made with no active account.
    case noActiveAccount

    /// Reads the three error shapes: `error`, `errors` by field, and `errors.system`.
    init(status: Int, body: Data) {
        let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
        let message = object?["error"] as? String
        let fields = (object?["errors"] as? [String: Any] ?? [:]).compactMapValues { $0 as? String }
        self = .server(status: status, message: message?.isEmpty == false ? message : nil, fields: fields)
    }

    var isUnauthorized: Bool {
        if case .server(401, _, _) = self { return true }
        return false
    }

    /// The text for a plain error alert. Never empty.
    var userMessage: String {
        switch self {
        case let .server(_, message, fields):
            if let message { return message }
            if !fields.isEmpty { return Self.sorted(fields).joined(separator: "\n") }
            return "Something went wrong. Please try again."
        case .network:
            return "We could not reach Skyclerk. Please check your connection and try again."
        case .invalidResponse, .noActiveAccount:
            return "Something went wrong. Please try again."
        }
    }

    /// The text for the "Ledger Errors" alert, where each field error is a starred line with a blank line between.
    var bulletedMessage: String {
        if case let .server(_, nil, fields) = self, !fields.isEmpty {
            return Self.sorted(fields).map { "* \($0)" }.joined(separator: "\n\n")
        }
        return userMessage
    }

    /// Orders field messages by field name, which is the order the server writes them in.
    private static func sorted(_ fields: [String: String]) -> [String] {
        fields.sorted { $0.key < $1.key }.map(\.value)
    }
}

extension Error {
    /// The text to show for any error an API call can throw.
    var userMessage: String { (self as? APIError ?? .invalidResponse).userMessage }
}
