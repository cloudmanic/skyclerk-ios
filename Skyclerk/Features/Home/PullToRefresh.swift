//
// PullToRefresh.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// How far a list is pulled down and what the strip behind it shows.
@MainActor
@Observable
final class PullState {
    enum Phase { case idle, refreshing, closing }

    /// The strip's height, which is also how far the list must be pulled.
    static let trigger: CGFloat = 60

    /// How far the content sits below its place.
    var drop: CGFloat = 0
    /// Whether a finger is on the list.
    var isDragging = false
    private(set) var phase = Phase.idle

    var isReady: Bool { phase == .idle && drop >= Self.trigger }
    /// Keeps the strip open while refreshing, but only once the finger is gone so the list does not jump under it.
    var holdsOpen: Bool { phase == .refreshing && !isDragging }

    /// How far the fixed bars sit below their place. While the strip is held open the rows go one point further,
    /// which shows a line of the page under the header, as in the hybrid.
    var barDrop: CGFloat { holdsOpen ? min(drop, Self.trigger) : drop }

    /// Refreshes when the finger lets go far enough down.
    func released(_ action: @escaping () async -> Void) {
        if isReady { refresh(action) }
    }

    /// Runs the action and keeps the strip open for the hybrid's fixed two seconds.
    func refresh(_ action: @escaping () async -> Void) {
        guard phase == .idle else { return }
        phase = .refreshing
        Task {
            Task { await action() }
            try? await Task.sleep(for: .seconds(2))
            phase = .closing
            try? await Task.sleep(for: .milliseconds(600))
            phase = .idle
        }
    }
}

/// A scrolling list with an optional fixed header and footer that all move down together to show the refresh strip.
struct PullToRefreshList<Header: View, Content: View, Footer: View>: View {
    var action: () async -> Void
    @ViewBuilder var header: Header
    /// Gets the height of the visible list.
    @ViewBuilder var content: (CGFloat) -> Content
    @ViewBuilder var footer: Footer

    @State private var pull = PullState()
    private var hasHeader: Bool { Header.self != EmptyView.self }

    var body: some View {
        VStack(spacing: 0) {
            header.modifier(FollowsPull(pull: pull)).zIndex(1)
            GeometryReader { area in
                ScrollView {
                    LazyVStack(spacing: 0) { content(area.size.height) }
                        // The list's top line, which only comes out from under the header while refreshing.
                        .overlay(alignment: .top) { if hasHeader { Palette.rowBorder.frame(height: 1).offset(y: -1) } }
                }
                .contentMargins(.top, pull.holdsOpen ? PullState.trigger + (hasHeader ? 1 : 0) : 0, for: .scrollContent)
                .animation(.easeOut(duration: 0.28), value: pull.holdsOpen)
                .scrollBounceBehavior(.always)
                .scrollIndicators(.hidden)
                // Lets the rows slide down with the footer instead of being cut off above it.
                .scrollClipDisabled()
                .onScrollGeometryChange(for: CGFloat.self) { max(0, -$0.contentOffset.y) } action: { _, drop in
                    pull.drop = drop
                    if pull.isDragging, drop >= 2 * PullState.trigger { pull.refresh(action) }
                }
                .onScrollPhaseChange { old, new in
                    pull.isDragging = new == .interacting
                    if old == .interacting, new != .interacting { pull.released(action) }
                }
            }
            footer.modifier(FollowsPull(pull: pull)).zIndex(1)
        }
        .background(alignment: .top) { RefreshStrip(pull: pull) }
    }
}

/// Moves a fixed bar down with the pulled list.
private struct FollowsPull: ViewModifier {
    var pull: PullState

    /// Reads the distance here so that only the bars redraw while pulling.
    func body(content: Content) -> some View { content.offset(y: pull.barDrop) }
}

/// The white strip behind the list.
private struct RefreshStrip: View {
    var pull: PullState

    var body: some View {
        if pull.drop > 0 {
            VStack(spacing: 5) {
                Group {
                    if pull.phase == .idle {
                        PullArrow()
                            .fill(.black)
                            .rotationEffect(.degrees(pull.isReady ? 180 : 0))
                            .scaleEffect(pull.isDragging || pull.isReady ? 1 : 0)
                            .animation(.easeInOut(duration: 0.2), value: pull.isReady)
                            .animation(.easeInOut(duration: 0.2), value: pull.isDragging)
                            .padding(.bottom, 1)
                    } else {
                        LinesSpinner()
                            .scaleEffect(pull.phase == .closing ? 0 : 1)
                            .animation(.easeInOut(duration: 0.2), value: pull.phase)
                            .padding(1)
                    }
                }
                .frame(width: 30, height: 31)
                Text(pull.phase == .idle ? "Pull to refresh" : "Refreshing...")
                    .ionicFont(16)
                    .foregroundStyle(.black)
                    .frame(height: 18)
            }
            .padding(.top, 3 + 1 / 3)
            .frame(maxWidth: .infinity)
            .frame(height: max(PullState.trigger, pull.barDrop), alignment: .top)
            .background(.white)
        }
    }
}

/// Ionicons' "ios-arrow-dropdown": a chevron in a ring, drawn on a 512-point grid.
private struct PullArrow: Shape {
    /// Outlines both strokes so that one fill paints them.
    func path(in rect: CGRect) -> Path {
        var ring = Path()
        ring.addEllipse(in: CGRect(x: 64, y: 64, width: 384, height: 384))
        var chevron = Path()
        chevron.move(to: CGPoint(x: 161.4, y: 224.4))
        chevron.addLine(to: CGPoint(x: 256.6, y: 320.4))
        chevron.addLine(to: CGPoint(x: 350.6, y: 226.7))
        var path = ring.strokedPath(StrokeStyle(lineWidth: 32))
        path.addPath(chevron.strokedPath(StrokeStyle(lineWidth: 38.6, lineCap: .round, lineJoin: .round)))
        return path.applying(CGAffineTransform(scaleX: rect.width / 512, y: rect.width / 512))
    }
}

/// Ionic's spinner of twelve fading lines.
private struct LinesSpinner: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let scale = size.width / 64
                context.translateBy(x: size.width / 2, y: size.height / 2)
                for index in 0..<12 {
                    let share = Double(index) / 12
                    let angle = 2 * Double.pi * share - .pi / 2
                    var line = Path()
                    line.move(to: CGPoint(x: 17 * scale * cos(angle), y: 17 * scale * sin(angle)))
                    line.addLine(to: CGPoint(x: 29 * scale * cos(angle), y: 29 * scale * sin(angle)))
                    let age = (now - share + 1).truncatingRemainder(dividingBy: 1)
                    context.stroke(line, with: .color(.black.opacity(1 - age)),
                                   style: StrokeStyle(lineWidth: 4 * scale, lineCap: .round))
                }
            }
        }
        .frame(width: 28, height: 28)
        .accessibilityHidden(true)
    }
}
