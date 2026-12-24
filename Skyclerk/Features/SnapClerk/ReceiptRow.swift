//
// ReceiptRow.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One receipt in the list: its picture, who and when, the amount once it is known, and the status stamp.
struct ReceiptRow: View {
    var receipt: Receipt
    /// Whether the receipt is the one shown beside the list on a wide window.
    var isSelected = false
    var open: () -> Void
    /// Offers another try on a rejected receipt. Nil leaves the key out.
    var snapAgain: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            Button(action: open) { row }
                .buttonStyle(RowButtonStyle())
                .disabled(receipt.isUploading)
                .accessibilityIdentifier("receipt-\(receipt.id)")
            if receipt.state == .rejected, let snapAgain {
                Button("Snap again", action: snapAgain)
                    .buttonStyle(.pill(size: .small))
                    .fixedSize()
                    .padding(.trailing, 12)
                    .accessibilityIdentifier("snap-again-\(receipt.id)")
            }
        }
        .background(isSelected ? Theme.panel : receipt.state == .rejected ? Theme.note : .clear)
        .overlay(alignment: .leading) { if isSelected { Theme.sun.frame(width: 6) } }
    }

    /// Whether the stamp has to share the text column, because a key stands at the end of the row.
    private var stampsInline: Bool { receipt.state == .rejected && snapAgain != nil }

    private var row: some View {
        HStack(spacing: 12) {
            ReceiptPicture(receipt: receipt)
            VStack(alignment: .leading, spacing: 4) {
                Text(receipt.title).type(Typography.bodyStrong).foregroundStyle(Theme.ink).lineLimit(1)
                Text(receipt.meta()).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(2)
                if stampsInline { stamp.padding(.top, 1) }
                if !receipt.labels.isEmpty {
                    FittingRow { ForEach(receipt.labels, id: \.self) { LabelChip($0) } }
                }
            }
            Spacer(minLength: 0)
            if !stampsInline {
                VStack(alignment: .trailing, spacing: 6) {
                    if receipt.amount != 0 { MoneyText(receipt.amount) }
                    if receipt.isUploading { ButtonSpinner(size: 8) } else { stamp }
                }
                .fixedSize()
            }
        }
        .padding(.leading, isSelected ? 16 : 12)
        .padding(.trailing, stampsInline ? 0 : 12)
        .padding(.vertical, 10)
        .frame(minHeight: 70)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var stamp: some View { PenWord(receipt.stamp.text, receipt.stamp.tone) }
}
