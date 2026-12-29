//
// PurchaseMessages.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import StoreKit

extension Error {
    /// The text for a purchase that failed, whether the App Store or the server refused it.
    var purchaseMessage: String {
        switch self as any Error {
        case PurchaseService.Failure.productUnavailable:
            "This subscription is not available right now. Please try again later."
        case PurchaseService.Failure.unverified:
            "The App Store could not confirm this purchase. Please try again."
        case is StoreKitError, is Product.PurchaseError:
            localizedDescription
        default:
            userMessage
        }
    }

    /// Whether the user closed one of the App Store's own dialogs, which needs no message.
    var isPurchaseCancelled: Bool {
        if case StoreKitError.userCancelled = self as any Error { return true }
        return false
    }
}
