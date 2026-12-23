//
// PhotoSource.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import PhotosUI
import SwiftUI

extension View {
    /// Offers the system sheet with the hybrid's choices, then hands over the photo as an upload-ready JPEG.
    /// `onPick` gets nil when the chosen photo cannot be read.
    func photoSource(isPresented: Binding<Bool>, onPick: @escaping (UploadImage?) -> Void) -> some View {
        modifier(PhotoSourceModifier(isPresented: isPresented, onPick: onPick))
    }
}

/// Chains the sheet, the library picker and the camera.
private struct PhotoSourceModifier: ViewModifier {
    @Binding var isPresented: Bool
    var onPick: (UploadImage?) -> Void

    @State private var showsLibrary = false
    @State private var showsCamera = false
    @State private var item: PhotosPickerItem?

    /// Adds the presentations to the screen.
    func body(content: Content) -> some View {
        content
            .confirmationDialog("Photo", isPresented: $isPresented, titleVisibility: .visible) {
                Button("From Photos") { showsLibrary = true }
                // The simulator has no camera, and opening it there crashes.
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take Picture") { showsCamera = true }
                }
                Button("Cancel", role: .cancel) {}
            }
            .photosPicker(isPresented: $showsLibrary, selection: $item, matching: .images)
            .onChange(of: item) { _, picked in
                guard let picked else { return }
                item = nil
                Task {
                    let data = try? await picked.loadTransferable(type: Data.self)
                    await finish(data.flatMap(UIImage.init(data:)))
                }
            }
            .fullScreenCover(isPresented: $showsCamera) {
                CameraView { image in
                    showsCamera = false
                    guard let image else { return }
                    UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    Task { await finish(image) }
                }
                .ignoresSafeArea()
            }
    }

    /// Shrinks the photo off the main thread and reports it.
    private func finish(_ image: UIImage?) async {
        guard let image else { return onPick(nil) }
        onPick(await ImagePreparer.prepare(image))
    }
}

/// The system camera.
private struct CameraView: UIViewControllerRepresentable {
    /// Gets nil when the user cancels.
    var onFinish: (UIImage?) -> Void

    /// Creates the delegate.
    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    /// Opens the camera.
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    /// Nothing to update.
    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    /// Receives the photo.
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void

        /// Starts with a callback.
        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        /// Hands over the photo.
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish(info[.originalImage] as? UIImage)
        }

        /// Reports a cancel.
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onFinish(nil) }
    }
}
