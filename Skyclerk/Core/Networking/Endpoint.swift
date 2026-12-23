//
// Endpoint.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// HTTP verbs the API uses.
enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

/// What a request carries.
enum RequestBody: Sendable {
    case none
    case json(any Encodable & Sendable)
    case multipart(MultipartForm)
}

/// One API call and the type its response decodes to.
struct Endpoint<Response: Decodable & Sendable>: Sendable {
    var method: HTTPMethod = .get
    var path: String
    var query: [URLQueryItem] = []
    var body: RequestBody = .none
    /// Login, registration and its configuration are called before a token exists.
    var requiresAuth = true
}

/// The response of calls that answer 204 or whose body nobody needs.
struct EmptyResponse: Decodable, Sendable, Equatable {
    /// Creates the value for an empty body.
    init() {}

    /// Accepts any body, because only the status matters.
    init(from decoder: Decoder) throws {}
}

/// A list response plus the paging header that came with it.
struct Page<Element: Sendable>: Sendable {
    var items: [Element]
    var isLastPage: Bool
}

extension Page: Equatable where Element: Equatable {}
