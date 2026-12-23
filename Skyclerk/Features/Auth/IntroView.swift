//
// IntroView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first screen of the signed-out flow. Placeholder: navigation works, the look is still to be built.
struct IntroView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 40) {
            Image(.logo).accessibilityLabel("Skyclerk")
            Button { app.router.push(.login) } label: {
                HStack(spacing: 10) {
                    Image(.plus)
                    Text("Add Your Skyclerk Account")
                }
            }
            .buttonStyle(GradientButtonStyle(gradient: .light, height: 60, fontSize: 20))
            .accessibilityIdentifier("intro-login")
            Button { app.router.push(.register) } label: {
                Text("Register for SkyClerk now!").ionicFont(16, .medium, tight: true).foregroundStyle(Palette.link)
            }
            .buttonStyle(TextButtonStyle())
            .accessibilityIdentifier("intro-register")
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .pageBackground(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("intro")
    }
}
