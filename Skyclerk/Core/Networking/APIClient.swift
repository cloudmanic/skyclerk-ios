//
// APIClient.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import OSLog

/// Turns endpoints into requests, sends them and decodes the answers.
struct APIClient: Sendable {
    /// Supplies the bearer token at the moment a request is built.
    typealias TokenProvider = @Sendable @MainActor () -> String?

    private static let log = Logger(subsystem: AppConfig.logSubsystem, category: "API")

    let baseURL: URL
    let transport: any HTTPTransport
    let token: TokenProvider

    /// Sends a call and decodes its body.
    func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response {
        try await perform(endpoint).0
    }

    /// Sends a list call and reads the paging headers next to it.
    func sendPage<Element>(_ endpoint: Endpoint<[Element]>) async throws -> Page<Element> {
        let (items, response) = try await perform(endpoint)
        // The server says "false" when there is nothing to page through at all.
        let isLast = response.value(forHTTPHeaderField: "X-Last-Page") == "true" || items.isEmpty
        let offset = response.value(forHTTPHeaderField: "X-Offset").flatMap(Int.init) ?? 0
        var total = response.value(forHTTPHeaderField: "X-No-Limit-Count").flatMap(Int.init)
        // A contact search without results still reports the count of all contacts.
        if items.isEmpty, offset == 0, total != nil { total = 0 }
        return Page(items: items, isLastPage: isLast, offset: offset, total: total)
    }

    /// Builds the URLRequest for an endpoint.
    func request<Response>(for endpoint: Endpoint<Response>, token: String?) throws -> URLRequest {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.path = endpoint.path
        if !endpoint.query.isEmpty {
            components.percentEncodedQuery = endpoint.query
                .map { "\(Self.escape($0.name))=\(Self.escape($0.value ?? ""))" }
                .joined(separator: "&")
        }
        guard let url = components.url else { throw APIError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.setValue(endpoint.accepts, forHTTPHeaderField: "Accept")
        if endpoint.requiresAuth, let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        switch endpoint.body {
        case .none:
            break
        case let .json(value):
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONCoding.encoder().encode(value)
        case let .multipart(form):
            request.setValue(form.contentType, forHTTPHeaderField: "Content-Type")
            request.httpBody = form.encoded()
        }
        return request
    }

    /// Sends the request, maps failures to APIError and decodes success.
    private func perform<Response>(_ endpoint: Endpoint<Response>) async throws -> (Response, HTTPURLResponse) {
        let request = try request(for: endpoint, token: await token())
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as APIError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            if (error as? URLError)?.code == .cancelled { throw CancellationError() }
            throw APIError.network
        }
        // Only the verb, path and status: queries, headers and bodies hold private data.
        Self.log.debug("\(endpoint.method.rawValue, privacy: .public) \(endpoint.path, privacy: .public) \(response.statusCode)")
        guard (200..<300).contains(response.statusCode) else {
            throw APIError(status: response.statusCode, body: data)
        }
        if let empty = EmptyResponse() as? Response { return (empty, response) }
        if let file = data as? Response { return (file, response) }
        do {
            return (try JSONCoding.decoder().decode(Response.self, from: data), response)
        } catch {
            Self.log.error("Unreadable response from \(endpoint.path, privacy: .public)")
            throw APIError.invalidResponse
        }
    }

    /// Escapes everything outside RFC 3986's unreserved set. URLComponents leaves "+" alone, which the server reads as a space.
    private static func escape(_ value: String) -> String {
        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? ""
    }
}
