//
// QuickAction.swift
//
// Created on 2026-12-29.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import UIKit

/// The choices behind a long press on the app's icon. Their names and pictures are in project.yml, because iOS shows
/// them without starting the app; the raw values are the types given there.
enum QuickAction: String, CaseIterable, Sendable {
    case snapReceipt = "snap-receipt"
    case addExpense = "add-expense"
    case addIncome = "add-income"
}

/// Only here to give the window its `SceneDelegate`, which SwiftUI has no other way to set.
final class AppDelegate: NSObject, UIApplicationDelegate {
    /// Names the class that hears about quick actions.
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

/// Holds the quick action the user chose until the root view takes it. SwiftUI puts this object in the environment.
@MainActor
@Observable
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    private(set) var quickAction: QuickAction?

    /// The app was not running: the choice comes with the new window.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        quickAction = options.shortcutItem.flatMap { QuickAction(rawValue: $0.type) }
    }

    /// The app was in the background. The camera and the system's pickers would cover what comes next, so they go.
    func windowScene(_ windowScene: UIWindowScene, performActionFor item: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        windowScene.keyWindow?.rootViewController?.dismiss(animated: false)
        quickAction = QuickAction(rawValue: item.type)
        completionHandler(quickAction != nil)
    }

    /// Hands the choice over once, so the same one can be made again later.
    func takeQuickAction() -> QuickAction? {
        defer { quickAction = nil }
        return quickAction
    }
}
