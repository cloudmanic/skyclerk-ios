//
// MultipartForm.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A multipart/form-data body with text fields and one file.
struct MultipartForm: Sendable, Equatable {
    /// The file part.
    struct File: Sendable, Equatable {
        var field: String
        var name: String
        var contentType: String
        var data: Data
    }

    var fields: [(name: String, value: String)] = []
    var file: File
    var boundary = "skyclerk-\(UUID().uuidString)"

    var contentType: String { "multipart/form-data; boundary=\(boundary)" }

    /// Builds the bytes to send. Text fields go first so the server has them when it reads the file.
    func encoded() -> Data {
        var data = Data()
        for field in fields {
            data.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(field.name)\"\r\n\r\n\(field.value)\r\n".utf8))
        }
        data.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(file.field)\"; filename=\"\(Self.quoted(file.name))\"\r\nContent-Type: \(file.contentType)\r\n\r\n".utf8))
        data.append(file.data)
        data.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return data
    }

    /// Escapes what would end the quoted file name early, the way browsers do.
    private static func quoted(_ name: String) -> String {
        name.replacingOccurrences(of: "\"", with: "%22").replacingOccurrences(of: "\r", with: "%0D")
            .replacingOccurrences(of: "\n", with: "%0A")
    }

    /// Compares every part; written by hand because tuples are not Equatable.
    static func == (lhs: MultipartForm, rhs: MultipartForm) -> Bool {
        lhs.fields.map(\.name) == rhs.fields.map(\.name) && lhs.fields.map(\.value) == rhs.fields.map(\.value)
            && lhs.file == rhs.file && lhs.boundary == rhs.boundary
    }
}
