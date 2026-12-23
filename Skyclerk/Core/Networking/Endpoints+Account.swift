//
// Endpoints+Account.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension Endpoint where Response == Account {
    /// Loads one account.
    static func account(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/account")
    }

    /// Saves an account. The server overwrites every field, so send a freshly loaded account back.
    static func updateAccount(_ account: Account, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/account", body: .json(account))
    }
}

extension Endpoint where Response == [Account] {
    /// Deletes the account and all its data. Answers with the accounts that are left.
    static func deleteAccount(accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/account/delete", body: .json([String: String]()))
    }
}

extension Endpoint where Response == Billing {
    /// Loads the account's subscription.
    static func billing(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/account/billing")
    }
}

extension Endpoint where Response == ProfitAndLoss {
    /// Loads this year's profit and loss.
    static func profitAndLoss(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/reports/pnl-current-year")
    }
}
