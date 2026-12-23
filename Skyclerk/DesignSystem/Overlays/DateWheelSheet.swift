//
// DateWheelSheet.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Ionic's bottom sheet with month, day and year wheels.
struct DateWheelSheet: View {
    let model: DatePickerModel
    @State private var month: Int
    @State private var day: Int
    @State private var year: Int

    /// Newest first, from this year back a hundred, as Ionic lists them.
    private let years: [Int]
    private static let calendar = Calendar(identifier: .gregorian)

    /// Opens on the model's date.
    init(model: DatePickerModel) {
        self.model = model
        let parts = Self.calendar.dateComponents([.year, .month, .day], from: model.date)
        let thisYear = Self.calendar.component(.year, from: Date())
        years = Array((thisYear - 100...thisYear).reversed())
        _month = State(initialValue: (parts.month ?? 1) - 1)
        _day = State(initialValue: (parts.day ?? 1) - 1)
        _year = State(initialValue: min(max(thisYear - (parts.year ?? thisYear), 0), 100))
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            sheet
        }
        .ignoresSafeArea(edges: .bottom)
        .onChange(of: [month, year]) { day = min(day, daysInMonth - 1) }
    }

    private var sheet: some View {
        VStack(spacing: 0) {
            Palette.hairline.frame(height: 1)
            HStack {
                toolbarButton("Cancel", .regular) { model.close(nil) }
                Spacer()
                toolbarButton("Done", .semibold) { model.close(chosenDate) }
            }
            .frame(height: 37)
            .zIndex(1)
            Palette.hairline.frame(height: 1)
            wheels
        }
        .frame(height: 260, alignment: .top)
        .background(.white)
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("date-picker")
    }

    private var wheels: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                WheelColumn(name: "Month", options: (1...12).map(Self.twoDigits), selection: $month, axisOffset: -59).frame(width: 76)
                WheelColumn(name: "Day", options: (1...daysInMonth).map(Self.twoDigits), selection: $day).frame(width: 54)
                WheelColumn(name: "Year", options: years.map(String.init), selection: $year, axisOffset: 59).frame(width: 76)
            }
            VStack(spacing: 0) {
                fade(from: .top, solidUntil: 0.11).frame(height: 79)
                Palette.hairline.frame(height: 1)
                Color.clear.frame(height: 37)
                Palette.hairline.frame(height: 1)
                fade(from: .bottom, solidUntil: 0.11)
            }
            .allowsHitTesting(false)
        }
        .frame(height: 220)
    }

    /// The white veil over the rows that are not selected.
    private func fade(from edge: UnitPoint, solidUntil stop: CGFloat) -> some View {
        LinearGradient(stops: [.init(color: .white, location: stop), .init(color: .white.opacity(0.8), location: 1)],
                       startPoint: edge, endPoint: edge == .top ? .bottom : .top)
    }

    /// Cancel or Done.
    private func toolbarButton(_ title: String, _ weight: Font.Weight, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .ionicFont(16, weight)
                .foregroundStyle(Palette.primary)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .offset(y: 3.5)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var daysInMonth: Int {
        let first = Self.calendar.date(from: DateComponents(year: years[year], month: month + 1, day: 1)) ?? Date()
        return Self.calendar.range(of: .day, in: .month, for: first)?.count ?? 31
    }

    /// The day on the wheels, at noon so no time zone shift can move it.
    private var chosenDate: Date {
        Self.calendar.date(from: DateComponents(year: years[year], month: month + 1, day: day + 1, hour: 12)) ?? model.date
    }

    /// "07" for 7.
    private static func twoDigits(_ value: Int) -> String { value < 10 ? "0\(value)" : "\(value)" }
}
