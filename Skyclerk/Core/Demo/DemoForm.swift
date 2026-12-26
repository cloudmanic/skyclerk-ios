//
// DemoForm.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import UIKit

/// The parts of an upload the app sent.
struct DemoForm {
    var fields: [String: String] = [:]
    private var name = ""
    private var data = Data()

    /// Takes a multipart body apart, or returns nil when the request has none.
    init?(_ request: URLRequest) {
        guard let type = request.value(forHTTPHeaderField: "Content-Type"), let body = request.httpBody,
              let boundary = type.components(separatedBy: "boundary=").dropFirst().first else { return nil }
        let marker = Data("--\(boundary)".utf8)
        let gap = Data("\r\n\r\n".utf8)
        var rest = body[...]
        while let start = rest.range(of: marker) {
            rest = rest[start.upperBound...]
            guard let end = rest.range(of: marker) else { break }
            // Two bytes of line break come before the next marker.
            let part = rest[..<end.lowerBound].dropLast(2)
            guard let split = part.range(of: gap) else { continue }
            let head = String(decoding: part[..<split.lowerBound], as: UTF8.self)
            let value = Data(part[split.upperBound...])
            let key = Self.quoted("name", in: head)
            if key == "file" {
                name = Self.quoted("filename", in: head)
                data = value
            } else {
                fields[key] = String(decoding: value, as: UTF8.self)
            }
        }
    }

    /// Stores the file and returns its id, or nil when the type is not allowed.
    func store(in account: inout DemoAccount) -> Int? {
        guard let file = try? UploadFile(data: data, name: name) else { return nil }
        let small = file.isPDF ? DemoFiles.thumbnail(title: "PDF", lines: [file.name]) : data
        return account.addFile(data, name: file.name.lowercased(), type: file.contentType, thumbnail: small)
    }

    /// Reads a quoted value such as `name="file"` from a part's headers.
    private static func quoted(_ key: String, in head: String) -> String {
        head.components(separatedBy: " \(key)=\"").dropFirst().first?.components(separatedBy: "\"").first ?? ""
    }
}
#endif
