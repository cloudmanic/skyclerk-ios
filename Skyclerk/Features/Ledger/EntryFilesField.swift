//
// EntryFilesField.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// The files of the entry in the editor, with keys to add more from the camera, the photo library and the Files app.
struct EntryFilesField: View {
    var files: EntryFiles

    @Environment(AppModel.self) private var app
    @State private var showsCamera = false
    @State private var showsLibrary = false
    @State private var showsImporter = false
    @State private var photos: [PhotosPickerItem] = []

    /// More at once would take minutes on a slow connection. The user can come back for others.
    private static let photoLimit = 20

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Receipts & files")
                Spacer(minLength: 8)
                Text("Pictures and PDFs").type(Typography.meta).foregroundStyle(Theme.ink2)
            }
            if !files.items.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 130), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(files.items) { FileTile(item: $0, onRemove: remove) }
                }
                ForEach(files.items) { item in
                    if case let .failed(reason) = item.state { failure(item, reason) }
                }
            }
            HStack(spacing: 8) {
                // The simulator has no camera, and opening it there crashes.
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    source("Camera", icon: "camera") { showsCamera = true }
                }
                source("Photos", icon: "photo.on.rectangle") { showsLibrary = true }
                source("Files", icon: "folder") { showsImporter = true }
            }
        }
        .motion(Motion.quick, value: files.items.map(\.id))
        .photosPicker(isPresented: $showsLibrary, selection: $photos, maxSelectionCount: Self.photoLimit, matching: .images)
        .onChange(of: photos) { _, picked in
            guard !picked.isEmpty else { return }
            photos = []
            for photo in picked { add(photo) }
        }
        .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.pdf, .image], allowsMultipleSelection: true) { result in
            for url in (try? result.get()) ?? [] {
                files.add(name: url.lastPathComponent, isPDF: url.pathExtension.lowercased() == "pdf",
                          load: { try await FileIntake.read(url) }, upload: upload)
            }
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraView { image in
                showsCamera = false
                if let image { add(image) }
            }
            .ignoresSafeArea()
        }
    }

    /// One of the keys that add something.
    private func source(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            // The icon goes on top, because three words beside icons do not fit a phone.
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 17, weight: .bold)).frame(height: 20)
                Text(title).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.pill(fills: true))
        .accessibilityLabel("Add from \(title)")
        .accessibilityIdentifier("files-\(title.lowercased())")
    }

    /// Why a file is not there, and another try when that can help.
    private func failure(_ item: EntryFiles.Item, _ reason: String) -> some View {
        HStack(spacing: 10) {
            Text("\(Text(item.name).fontWeight(.bold)): \(reason)").type(Typography.meta).foregroundStyle(Theme.red)
            Spacer(minLength: 0)
            if files.canRetry(item.id) {
                Button("Try again") { files.retry(item.id, upload: upload) }.buttonStyle(.pill(size: .small)).fixedSize()
            }
        }
    }

    /// Sends one file and passes its progress on.
    private var upload: EntryFiles.Upload {
        { [api = app.api] file, report in
            try await UploadProgress.$report.withValue(report) { try await api.uploadFile(file) }
        }
    }

    /// Adds a photo from the library. It may still have to come from iCloud, which happens when its turn comes.
    private func add(_ photo: PhotosPickerItem) {
        files.add(name: "Photo", load: {
            guard let data = try? await photo.loadTransferable(type: Data.self) else { throw FileIntake.unreadable }
            return try await FileIntake.read(photo: data)
        }, upload: upload)
    }

    /// Adds a photo just taken, and keeps it in the library like any other.
    private func add(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        files.add(name: "Photo", load: {
            guard let jpeg = await ImagePreparer.prepare(image) else { throw FileIntake.unreadable }
            return UploadFile(jpeg)
        }, upload: upload)
    }

    /// Takes a file off the entry.
    private func remove(_ item: EntryFiles.Item) {
        Haptics.select()
        files.remove(item.id)
    }
}

/// One file in the editor: its picture, how far it is, and a key to take it off.
private struct FileTile: View {
    var item: EntryFiles.Item
    var onRemove: (EntryFiles.Item) -> Void

    var body: some View {
        FileThumb(image: item.preview, url: thumbnailURL, isPDF: item.isPDF)
            .overlay { status }
            .overlay(alignment: .topTrailing) {
                Button { onRemove(item) } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 26, height: 26)
                        .inkBox(Theme.sheet, radius: 8)
                        .padding(5)
                        .frame(width: Metrics.minTap, height: Metrics.minTap, alignment: .topTrailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())
                .accessibilityLabel("Remove \(item.name)")
                .accessibilityIdentifier("file-remove-\(item.id)")
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(item.name)
            .accessibilityIdentifier("file-\(item.id)")
    }

    private var thumbnailURL: URL? { if case let .saved(file) = item.state { file.thumbnailURL } else { nil } }

    /// What covers the picture until the file has arrived.
    @ViewBuilder private var status: some View {
        switch item.state {
        case .saved: EmptyView()
        case .waiting: veil("Waiting", share: 0)
        case let .sending(share): veil(share >= 1 ? "Processing" : "\(Int(share * 100))%", share: share)
        case .failed:
            RoundedRectangle(cornerRadius: Metrics.Radius.small).strokeBorder(Theme.red, lineWidth: Metrics.Border.key)
                .overlay(alignment: .bottom) { PenWord("Not added", .red).background(Theme.sheet).padding(.bottom, 10) }
                .allowsHitTesting(false)
        }
    }

    /// A dark band with the share sent and a sun bar that grows with it.
    private func veil(_ text: String, share: Double) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(text).type(Typography.meta).fontWeight(.bold).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            Theme.rule.frame(height: 5).overlay(alignment: .leading) {
                GeometryReader { bar in Theme.sun.frame(width: bar.size.width * min(1, max(0.04, share))) }
            }
            .clipShape(Capsule())
        }
        .padding(8)
        .background(Theme.hero)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .clipShape(RoundedRectangle(cornerRadius: Metrics.Radius.small))
        .motion(Motion.quick, value: share)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }
}
