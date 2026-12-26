//
// ReportExport.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// Writes comma-separated text that spreadsheets open without questions.
enum CSV {
    /// The rows as one text, each line ended the way the format asks for.
    static func text(_ rows: [[String]]) -> String {
        rows.map { $0.map(field).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
    }

    /// One value, quoted when a comma, a quote or a line break in it would split the row.
    static func field(_ value: String) -> String {
        // Scalars, since Swift reads a carriage return and a line feed together as one character.
        guard value.unicodeScalars.contains(where: { [",", "\"", "\r", "\n"].contains($0) }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// An amount as a bare number with a point and two decimals, which every spreadsheet reads as a number
    /// whatever the account's currency is.
    static func amount(_ amount: Decimal) -> String {
        amount.formatted(.number.locale(Locale(identifier: "en_US_POSIX")).grouping(.never).precision(.fractionLength(2))
            .rounded(rule: .toNearestOrAwayFromZero))
    }
}

/// A report as a file for the share sheet. The file is only written when it is really shared.
struct ReportFile: Transferable, Sendable, Equatable {
    /// The file's name with its ending, such as "skyclerk-income-by-contact.csv".
    var name: String
    var text: String

    /// Writes the file and returns where it is. It starts with a byte order mark, without which Excel misreads
    /// names with accents.
    func write() throws -> URL { try Self.save(Data(("\u{FEFF}" + text).utf8), as: name) }

    /// Writes data into a temporary folder of its own, so the name stays as given, and returns where it is.
    static func save(_ data: Data, as name: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "reports-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try data.write(to: url, options: .atomic)
        return url
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { file in SentTransferredFile(try file.write()) }
    }
}
