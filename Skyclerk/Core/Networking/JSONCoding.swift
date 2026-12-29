//
// JSONCoding.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// JSON settings shared by every call.
enum JSONCoding {
    /// Reads Go's dates, which carry zero to nine fraction digits and "Z" or a numeric offset.
    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            guard let date = ServerDate.parse(text) else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Bad date"))
            }
            return date
        }
        return decoder
    }

    /// Writes dates the way JavaScript does. Sorted keys keep requests comparable in tests.
    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(ServerDate.string(from: date))
        }
        return encoder
    }
}

extension KeyedDecodingContainer {
    /// Decodes a value, falling back when the key is missing or null, so one absent field never loses a whole list.
    func value<T: Decodable>(_ key: Key, default fallback: T) throws -> T {
        try decodeIfPresent(T.self, forKey: key) ?? fallback
    }

    /// Decodes an amount of money. The server adds amounts up as binary fractions, so 2176.12 can arrive as 2176.120000000001.
    func cents(_ key: Key) throws -> Decimal {
        var raw = try value(key, default: Decimal(0))
        var rounded = Decimal()
        NSDecimalRound(&rounded, &raw, 2, .plain)
        return rounded
    }

    /// Decodes a date, treating Go's zero time as "not set".
    func setDate(_ key: Key) throws -> Date? {
        guard let date = try decodeIfPresent(Date.self, forKey: key) else { return nil }
        return date.timeIntervalSince1970 < -60_000_000_000 ? nil : date
    }
}
