//
// PaywallParts.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One plan to choose, as a line of a form. The chosen one's name is circled in pen.
struct PlanRow: View {
    var plan: SubscriptionPlan
    var price: String
    /// How many percent it saves, on the better deal only.
    var saving: Int?
    var isOn: Bool
    var action: () -> Void

    var body: some View {
        Button {
            action()
            Haptics.select()
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    // The padding is the loop's room. The offset keeps the word on the page's left edge.
                    Text(plan.rawValue).type(Typography.cardTitle).foregroundStyle(Theme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .looped(isOn)
                        .padding(.leading, -12)
                    if let saving {
                        ViewThatFits(in: .horizontal) {
                            PenWord("Best deal · save \(saving)%", .blue)
                            PenWord("Save \(saving)%", .blue)
                        }
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(price).type(Typography.moneyBig).foregroundStyle(Theme.ink)
                    Text(plan.period).type(Typography.label).foregroundStyle(Theme.ink2)
                }
                .lineLimit(1)
                .fixedSize()
            }
            .padding(.vertical, 10)
            .frame(minHeight: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
        .motion(Motion.quick, value: isOn)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("plan-\(plan.rawValue)")
    }
}

/// What a subscription includes, ticked off line by line.
struct PaywallFeatures: View {
    private static let features: [(amount: String, what: String)] = [
        ("Unlimited", "transactions"), ("Unlimited", "contacts"), ("Unlimited", "storage"), ("100", "Snap!Clerks a month"),
    ]

    var body: some View {
        RowGroup("What you get") {
            ForEach(Self.features, id: \.what) { feature in
                HStack(spacing: 12) {
                    PenSign(.tick, color: Theme.green, size: 20)
                    Text("\(Text(feature.amount).fontWeight(.bold)) \(feature.what)").type(Typography.body).foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 8)
                .frame(minHeight: 46)
                .accessibilityElement(children: .combine)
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
        RowGroup("Good to know") {
            ForEach(Self.questions, id: \.ask) { question in
                VStack(alignment: .leading, spacing: 4) {
                    Text(question.ask).type(Typography.mini).foregroundStyle(Theme.ink)
                    Text(question.answer).type(Typography.small).foregroundStyle(Theme.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
