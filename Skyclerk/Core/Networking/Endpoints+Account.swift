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

    /// Creates another account. It shares the subscription of the account in the path.
    static func createAccount(name: String, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/account/new", body: .json(["name": name]))
    }

    /// Turns an account's star on or off. The account in the path is the one to star, and need not be the open one.
    static func starAccount(_ isStarred: Bool, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/account/star", body: .json(["starred": isStarred]))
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

extension Endpoint where Response == [BillingInvoice] {
    /// Lists the trial and every payment.
    static func billingHistory(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/account/billing-history")
    }
}

extension Endpoint where Response == [User] {
    /// Lists the people who can open the account.
    static func users(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/users")
    }
}

extension Endpoint where Response == [Invite] {
    /// Lists the invites that are still open.
    static func invites(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/users/invite")
    }
}

extension Endpoint where Response == EmptyResponse {
    /// Deletes everything in the account but keeps the account, and puts the default categories back.
    static func clearAccount(accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/account/clear", body: .json([String: String]()))
    }

    /// Invites someone. A person who has a login already is added at once.
    static func inviteUser(_ request: InviteRequest, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/users/invite", body: .json(request))
    }

    /// Takes a person off the account. Their login stays.
    static func removeUser(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/users/\(id)")
    }

    /// Withdraws an invite.
    static func removeInvite(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/user-invite/\(id)")
    }
}
