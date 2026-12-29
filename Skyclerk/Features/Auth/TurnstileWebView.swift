//
// TurnstileWebView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI
import WebKit

/// Runs Cloudflare's widget in a web view that claims to be the server's own site,
/// because the server checks which host the widget was solved on.
struct TurnstileWebView: UIViewRepresentable {
    var siteKey: String
    var baseURL: URL
    var onEvent: (TurnstileEvent) -> Void

    /// The page around the widget. The action must be "register" or the server rejects the token.
    nonisolated static func html(siteKey: String) -> String {
        let key = siteKey.filter { $0.isASCII && ($0.isLetter || $0.isNumber || "-_.".contains($0)) }
        return """
        <!DOCTYPE html>
        <html><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
        <style>html,body{margin:0;padding:0;background:transparent;overflow:hidden}</style></head>
        <body><div id="widget"></div>
        <script>
        function send(event, token) {
          window.webkit.messageHandlers.turnstile.postMessage({event: event, token: token || ""});
        }
        function ready() {
          turnstile.render("#widget", {
            sitekey: "\(key)", action: "register", size: "flexible", theme: "auto",
            callback: function (token) { send("token", token); },
            "expired-callback": function () { send("expired"); },
            "error-callback": function () { send("error"); }
          });
        }
        </script>
        <script src="https://challenges.cloudflare.com/turnstile/v0/api.js?onload=ready&render=explicit" async onerror="send('error')"></script>
        </body></html>
        """
    }

    /// Creates the delegate that receives the page's messages.
    func makeCoordinator() -> Coordinator { Coordinator(onEvent: onEvent) }

    /// Creates the web view with nothing kept between uses, and loads the page.
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.userContentController.add(context.coordinator, name: "turnstile")
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.navigationDelegate = context.coordinator
        view.uiDelegate = context.coordinator
        view.loadHTMLString(Self.html(siteKey: siteKey), baseURL: baseURL)
        return view
    }

    /// Keeps the callback current.
    func updateUIView(_ view: WKWebView, context: Context) { context.coordinator.onEvent = onEvent }

    /// Breaks the retain cycle the message handler creates.
    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "turnstile")
    }

    /// Passes messages on and sends the widget's own links to the browser.
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
        var onEvent: (TurnstileEvent) -> Void

        /// Starts with a callback.
        init(onEvent: @escaping (TurnstileEvent) -> Void) { self.onEvent = onEvent }

        /// Receives a message from the page.
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            if let event = TurnstileEvent(message: message.body) { onEvent(event) }
        }

        /// Reports a page that could not load.
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: any Error) { onEvent(.failed) }

        /// Opens links that ask for a new window, such as Cloudflare's privacy page, in the browser.
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url, url.scheme == "https" { UIApplication.shared.open(url) }
            return nil
        }
    }
}
