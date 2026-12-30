//
// AppModel+Stars.swift
//
// Created on 2026-12-30.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The stars that were changed here and are not yet stored on the server.
struct StarChanges {
    /// What the user wants, by account.
    var wanted: [Int: Bool] = [:]
    /// How many changes the server has answered.
    var finished = 0
}

/// The stars that put accounts first in every list.
extension AppModel {
    /// Turns an account's star on or off. The lists change at once, and go back if the server refuses.
    func toggleStar(accountID id: Int) async {
        guard let before = user?.accounts.first(where: { $0.id == id })?.isStarred else { return }
        let isSending = starChanges.wanted[id] != nil
        starChanges.wanted[id] = !before
        showStar(!before, accountID: id)
        // The request under way sends the newest choice next. Two at once could arrive in the wrong order.
        guard !isSending else { return }
        let token = session.token
        var stored = before, sent: Bool?, failure: (any Error)?
        do {
            while let next = starChanges.wanted[id], next != sent {
                sent = next
                stored = try await api.starAccount(id: id, isStarred: next).isStarred
                guard session.token == token else { return }
            }
        } catch {
            failure = error
        }
        guard session.token == token else { return }
        starChanges.wanted[id] = nil
        starChanges.finished += 1
        showStar(stored, accountID: id)
        guard let failure else { return }
        Haptics.warning()
        await overlays.message("Oops!", failure.userMessage)
    }

    /// Keeps the stars on screen in a user that was asked for before the server had them all. `finished` is the count
    /// from when the user was asked for.
    func keepNewerStars(in user: inout User, since finished: Int) {
        guard !starChanges.wanted.isEmpty || starChanges.finished != finished else { return }
        for shown in self.user?.accounts ?? [] {
            guard let index = user.accounts.firstIndex(where: { $0.id == shown.id }) else { continue }
            user.accounts[index].isStarred = shown.isStarred
        }
    }

    /// Shows an account with or without a star.
    private func showStar(_ isStarred: Bool, accountID id: Int) {
        guard var user, let index = user.accounts.firstIndex(where: { $0.id == id }),
              user.accounts[index].isStarred != isStarred else { return }
        user.accounts[index].isStarred = isStarred
        Motion.animate(Motion.quick) { setUser(user) }
    }
}
