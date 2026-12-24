//
// Endpoints+Auth.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension Endpoint where Response == LoginResponse {
    /// Exchanges an email and password for a token.
    static func login(email: String, password: String, clientID: String) -> Endpoint {
        Endpoint(method: .post, path: "/oauth/token",
                 body: .json(LoginRequest(username: email, password: password, clientID: clientID)),
                 requiresAuth: false)
    }
}

extension Endpoint where Response == RegisterResponse {
    /// Creates a user and their first account.
    static func register(_ request: RegisterRequest) -> Endpoint {
        Endpoint(method: .post, path: "/register", body: .json(request), requiresAuth: false)
    }
}

extension Endpoint where Response == RegistrationConfig {
    /// Fetches the public key for the security check on the register screen.
    static func registrationConfig() -> Endpoint {
        Endpoint(path: "/registration-config", requiresAuth: false)
    }
}

extension Endpoint where Response == User {
    /// The signed-in user and every account they can open.
    static func me() -> Endpoint { Endpoint(path: "/oauth/me") }
}

extension Endpoint where Response == PingResponse {
    /// Checks the token and the account's subscription.
    static func ping(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/ping")
    }
}

extension Endpoint where Response == EmptyResponse {
    /// Emails a link to set a new password.
    static func forgotPassword(email: String) -> Endpoint {
        Endpoint(method: .post, path: "/forgot-password", body: .json(ForgotPasswordRequest(email: email)), requiresAuth: false)
    }

    /// Sends a message to support.
    static func contactSupport(_ request: SupportRequest) -> Endpoint {
        Endpoint(method: .post, path: "/support/contact-us", body: .json(request), requiresAuth: false)
    }

    /// Changes the user's name and email.
    static func updateProfile(_ request: ProfileRequest, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/me", body: .json(request))
    }

    /// Changes the user's password.
    static func changePassword(_ request: PasswordRequest, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/me/change-password", body: .json(request))
    }

    /// Records a subscription bought in the App Store.
    static func reportSubscription(_ plan: SubscriptionPlan, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/account/apple-in-app",
                 body: .json(["active": "yes", "plan": plan.rawValue]))
    }
}
