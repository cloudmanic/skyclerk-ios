//
// ReceiptSource.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import AVFoundation
import PhotosUI
import SwiftUI

/// Where a receipt comes from.
enum ReceiptSource: Equatable, Sendable {
    case camera
    case library
    case file

    /// Whether the camera can be used right now.
    enum CameraAccess: Equatable {
        case ready
        case missing
        case denied
    }

    /// Checks the camera first, because opening it without one crashes and without permission shows only black.
    @MainActor static var cameraAccess: CameraAccess {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return .missing }
        return [.denied, .restricted].contains(AVCaptureDevice.authorizationStatus(for: .video)) ? .denied : .ready
    }
}

extension View {
    /// Opens the camera, the photo library or the Files app while `source` is set, and hands over a file ready to
    /// upload or the reason there is none. `source` turns nil when the user is done choosing.
    func receiptSource(_ source: Binding<ReceiptSource?>, onPick: @escaping (ReceiptSource, Result<UploadFile, APIError>) -> Void) -> some View {
        modifier(ReceiptSourceModifier(source: source, onPick: onPick))
    }
}

/// The system screens behind `receiptSource`.
private struct ReceiptSourceModifier: ViewModifier {
    @Binding var source: ReceiptSource?
    var onPick: (ReceiptSource, Result<UploadFile, APIError>) -> Void

    @State private var photo: PhotosPickerItem?

    /// Adds the presentations to the screen.
    func body(content: Content) -> some View {
        content
            .photosPicker(isPresented: shows(.library), selection: $photo, matching: .images)
            .onChange(of: photo) { _, picked in
                guard let picked else { return }
                photo = nil
                finish(.library) { () async throws(APIError) in
                    guard let data = try? await picked.loadTransferable(type: Data.self) else { throw ReceiptFile.unreadable }
                    return try await ReceiptFile.read(data, name: "")
                }
            }
            .fileImporter(isPresented: shows(.file), allowedContentTypes: [.pdf, .image]) { result in
                finish(.file) { () async throws(APIError) in
                    guard let url = try? result.get() else { throw ReceiptFile.unreadable }
                    return try await ReceiptFile.read(url)
                }
            }
            .fullScreenCover(isPresented: shows(.camera)) {
                CameraView { image in
                    source = nil
                    guard let image else { return }
                    UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    finish(.camera) { () async throws(APIError) in
                        guard let photo = await ImagePreparer.prepare(image) else { throw ReceiptFile.unreadable }
                        return UploadFile(photo)
                    }
                }
                .ignoresSafeArea()
            }
    }

    /// Whether one of the system screens is up. The system closes them by itself, which clears the source.
    private func shows(_ kind: ReceiptSource) -> Binding<Bool> {
        Binding { source == kind } set: { isShown in if !isShown, source == kind { source = nil } }
    }

    /// Waits for the file and reports it.
    private func finish(_ kind: ReceiptSource, _ read: @escaping () async throws(APIError) -> UploadFile) {
        Task {
            do throws(APIError) {
                onPick(kind, .success(try await read()))
            } catch {
                onPick(kind, .failure(error))
            }
        }
    }
}
