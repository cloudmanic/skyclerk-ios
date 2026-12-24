//
// ReceiptRow.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One receipt in the list: a pen sign for how it is doing, its picture, who and when, the amount once it is known,
/// and the status in pen.
struct ReceiptRow: View {
    var receipt: Receipt
    /// Whether the receipt is the one shown beside the list on a wide window.
    var isSelected = false
    var open: () -> Void
    /// Offers another try on a rejected receipt. Nil leaves the link out.
    var snapAgain: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            Button(action: open) { row }
                .buttonStyle(RowButtonStyle())
                .disabled(receipt.isUploading)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("receipt-\(receipt.id)")
            if receipt.state == .rejected, let snapAgain {
                Button("Snap again", action: snapAgain)
                    .buttonStyle(.link)
                    .fixedSize()
                    .accessibilityIdentifier("snap-again-\(receipt.id)")
            }
        }
    }

    /// Whether the status word has to share the text column, because a link stands at the end of the row.
    private var hasInlineWord: Bool { receipt.state == .rejected && snapAgain != nil }

    private var row: some View {
        HStack(spacing: 10) {
            sign
            ReceiptPicture(receipt: receipt)
            VStack(alignment: .leading, spacing: 4) {
                Text(receipt.title).type(Typography.name).foregroundStyle(isSelected ? Theme.onSun : Theme.ink).lineLimit(2)
                    .marked(isOn: isSelected, outset: 5)
                Text(receipt.meta()).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(2)
                if hasInlineWord { word }
                if !receipt.labels.isEmpty {
                    FittingRow(spacing: 8) { ForEach(receipt.labels, id: \.self) { LabelChip($0) } }
                }
            }
            Spacer(minLength: 0)
            if !hasInlineWord {
                VStack(alignment: .trailing, spacing: 4) {
                    if receipt.amount != 0 { MoneyText(receipt.amount) }
                    if receipt.isUploading { ButtonSpinner(size: 8) } else { word }
                }
                .fixedSize()
            }
        }
        .padding(.vertical, 9)
        .frame(minHeight: 66)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// The mark at the front: filed, not filed, or still being read.
    @ViewBuilder private var sign: some View {
        switch receipt.state {
        case .pending: PenSign(.wait, color: Theme.ink)
        case .processed: PenSign(.tick, color: Theme.green)
        case .rejected: PenSign(.cross, color: Theme.red, size: 20).frame(width: 22)
        }
    }

    private var word: some View { PenWord(receipt.stamp.text, receipt.stamp.tone) }
}
