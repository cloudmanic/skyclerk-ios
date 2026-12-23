//
// TestProxy.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Network
import Synchronization

/// Stands between the app and the test server, to make it slow, unreachable or give an answer of the test's choosing.
/// Calls are named like "GET ping" or "POST snapclerk": the method and the end of the path.
final class TestProxy: Sendable {
    /// What to do with the calls that come in.
    struct Rules: Sendable {
        var isOffline = false
        var delays: [String: Double] = [:]
        var answers: [String: String] = [:]
    }

    let rules = Mutex(Rules())
    private let upstream: URL
    private let listener: NWListener

    /// Listens on a free port of this Mac.
    init(to upstream: URL) async throws {
        self.upstream = upstream
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] connection in
            connection.start(queue: .global())
            self?.read(connection, Data())
        }
        listener.start(queue: .global())
        for _ in 0..<50 where (listener.port?.rawValue ?? 0) == 0 { try await Task.sleep(for: .milliseconds(100)) }
        guard (listener.port?.rawValue ?? 0) != 0 else { throw URLError(.cannotConnectToHost) }
    }

    /// Frees the port.
    deinit { listener.cancel() }

    /// The address to give the app.
    var url: String { "http://127.0.0.1:\(listener.port?.rawValue ?? 0)" }

    /// Collects one request, whose length is only known once its headers are in.
    private func read(_ connection: NWConnection, _ received: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [self] data, _, isDone, error in
            let all = received + (data ?? Data())
            guard error == nil, let end = all.range(of: Data("\r\n\r\n".utf8)) else {
                return isDone || error != nil ? connection.cancel() : read(connection, all)
            }
            let lines = String(decoding: all[..<end.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
            var headers: [String: String] = [:]
            for line in lines.dropFirst() {
                let parts = line.split(separator: ":", maxSplits: 1)
                if parts.count == 2 { headers[parts[0].lowercased()] = parts[1].trimmingCharacters(in: .whitespaces) }
            }
            let body = Data(all[end.upperBound...])
            if body.count < Int(headers["content-length"] ?? "") ?? 0, !isDone { return read(connection, all) }
            let start = lines[0].components(separatedBy: " ")
            guard start.count > 1 else { return connection.cancel() }
            Task { [headers] in await answer(connection, method: start[0], target: start[1], headers: headers, body: body) }
        }
    }

    /// Applies the rules, and passes the call on when none of them answers it.
    private func answer(_ connection: NWConnection, method: String, target: String, headers: [String: String], body: Data) async {
        let call = "\(method) \(target.components(separatedBy: "?")[0].components(separatedBy: "/").last ?? "")"
        if let delay = rules.withLock({ $0.delays[call] }) { try? await Task.sleep(for: .seconds(delay)) }
        let (isOffline, fixed) = rules.withLock { ($0.isOffline, $0.answers[call]) }
        if isOffline { return connection.cancel() }
        if let fixed { return reply(connection, 200, ["Content-Type": "application/json"], Data(fixed.utf8)) }
        guard let url = URL(string: upstream.absoluteString + target) else { return connection.cancel() }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body.isEmpty ? nil : body
        for name in ["authorization", "content-type"] { request.setValue(headers[name], forHTTPHeaderField: name) }
        guard let (data, response) = try? await URLSession.shared.data(for: request), let response = response as? HTTPURLResponse else {
            return connection.cancel()
        }
        var kept: [String: String] = [:]
        for name in ["Content-Type", "X-Last-Page"] { kept[name] = response.value(forHTTPHeaderField: name) }
        reply(connection, response.statusCode, kept, data)
    }

    /// Sends the answer and hangs up, so every call has a connection of its own.
    private func reply(_ connection: NWConnection, _ status: Int, _ headers: [String: String], _ body: Data) {
        var head = "HTTP/1.1 \(status) Answer\r\nContent-Length: \(body.count)\r\nConnection: close\r\n"
        for (name, value) in headers { head += "\(name): \(value)\r\n" }
        connection.send(content: Data((head + "\r\n").utf8) + body, completion: .contentProcessed { _ in connection.cancel() })
    }
}
