//
// IntroView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first screen of the signed-out flow: the logo over a panel that offers registration.
struct IntroView: View {
    @Environment(AppModel.self) private var app

    /// How the hybrid splits the screen between the logo and the panel.
    private static let split: CGFloat = 0.7

    var body: some View {
        GeometryReader { screen in
            VStack(spacing: 0) {
                welcome(width: screen.size.width * 0.86)
                    .frame(maxWidth: .infinity)
                    // The hybrid draws the panel's edge on a whole point.
                    .frame(height: (screen.size.height * Self.split).rounded())
                registerPanel
            }
        }
        .ignoresSafeArea()
        .pageBackground(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("intro")
    }

    /// The logo and the way in for people with an account.
    private func welcome(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            Image(.logo)
                .resizable()
                .aspectRatio(305.7 / 113.19, contentMode: .fit)
                .padding(.horizontal, 20)
                .padding(.top, 40)
                .padding(.bottom, 43)
                .accessibilityLabel("Skyclerk")
            Button { app.router.push(.login) } label: {
                HStack(spacing: 10) {
                    Image(.plus)
                    // The system spaces 20-point text tighter than the hybrid's web view does.
                    Text("Add Your Skyclerk Account").tracking(-0.46)
                }
            }
            .buttonStyle(GradientButtonStyle(gradient: .light, height: 60, fontSize: 20))
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
            .accessibilityIdentifier("intro-login")
        }
        .frame(width: width)
    }

    private var registerPanel: some View {
        VStack(spacing: 10) {
            Text("Don’t have an account?")
                .ionicFont(16)
                .foregroundStyle(.white)
                .darkTextShadow()
                .frame(height: 18)
            Button { app.router.push(.register) } label: {
                Text("Register for SkyClerk now!")
                    .ionicFont(16, .medium, tight: true)
                    .foregroundStyle(Palette.link)
                    .frame(height: 20)
            }
            .buttonStyle(TextButtonStyle())
            .accessibilityIdentifier("intro-register")
        }
        .padding(.bottom, 4)
        .padding(.top, 1 / 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Palette.introBottom
                .overlay(alignment: .top) { Palette.introBorder.frame(height: 1) }
                .overlay(alignment: .top) { Notch().offset(x: 1, y: -14) }
        }
    }
}

/// The small arrow on the panel's top edge: a turned square whose upper two sides carry the panel's border.
private struct Notch: View {
    var body: some View {
        Palette.introBottom
            .overlay(alignment: .top) { Palette.introBorder.frame(height: 1) }
            .overlay(alignment: .leading) { Palette.introBorder.frame(width: 1) }
            .frame(width: 32, height: 32)
            .rotationEffect(.degrees(45))
            .accessibilityHidden(true)
    }
}
