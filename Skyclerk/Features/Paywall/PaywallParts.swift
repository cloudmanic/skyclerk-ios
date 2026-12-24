//
// PaywallParts.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One plan to choose. The chosen one is ticked and stands on a shadow like a key.
struct PlanCard: View {
    var plan: SubscriptionPlan
    var price: String
    /// How many percent it saves, on the better deal only.
    var saving: Int?
    var isOn: Bool
    var action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.Radius.card)
        Button {
            action()
            Haptics.select()
        } label: {
            HStack(spacing: 14) {
                CheckMark(isOn: isOn, isRound: true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(plan.rawValue).type(Typography.name).foregroundStyle(Theme.ink)
                    if let saving {
                        ViewThatFits(in: .horizontal) {
                            Tag("Best deal · save \(saving)%")
                            Tag("Save \(saving)%")
                        }
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(price).type(Typography.moneyBig.sized(22)).foregroundStyle(Theme.ink)
                    Text(plan.period).type(Typography.meta).foregroundStyle(Theme.mute)
                }
                .lineLimit(1)
                .fixedSize()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 72)
            .inkBox(isOn ? Theme.note : Theme.card, line: isOn ? Theme.keyLine : Theme.line, width: isOn ? Metrics.Border.key : Metrics.Border.card)
            .background { shape.fill(isOn ? Theme.keyLine : .clear).offset(y: 4) }
            .contentShape(shape)
        }
        .buttonStyle(PressDimStyle())
        .motion(Motion.quick, value: isOn)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("plan-\(plan.rawValue)")
    }
}

/// What a subscription includes, on the till.
struct PaywallFeatures: View {
    private static let features: [(amount: String, what: String)] = [
        ("Unlimited", "transactions"), ("Unlimited", "contacts"), ("Unlimited", "storage"), ("100", "Snap!Clerks a month"),
    ]

    var body: some View {
        TillCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel("What you get")
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .topLeading), GridItem(.flexible(), alignment: .topLeading)], spacing: 14) {
                    ForEach(Self.features, id: \.what) { feature in
                        VStack(alignment: .leading, spacing: 1) {
                            Text(feature.amount).type(Typography.cardTitle).foregroundStyle(Theme.sun)
                            Text(feature.what).type(Typography.small)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

/// The questions people ask before paying.
struct PaywallQuestions: View {
    private static let questions: [(ask: String, answer: String)] = [
        ("Is there a free version?", "Every account starts with a free 15-day trial. After that, Skyclerk needs a plan."),
        ("What if I change my mind?", "Cancel any time in your Apple account settings. You keep Skyclerk until the end of the time you paid for."),
        ("Can I get a refund?", "Apple handles refunds for App Store purchases, at reportaproblem.apple.com."),
        ("Are updates included?", "Yes. Every improvement is part of your plan."),
    ]

    var body: some View {
        GroupCard("Good to know") {
            ForEach(Self.questions, id: \.ask) { question in
                VStack(alignment: .leading, spacing: 4) {
                    Text(question.ask).type(Typography.bodyStrong).foregroundStyle(Theme.ink)
                    Text(question.answer).type(Typography.small).foregroundStyle(Theme.mute).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
