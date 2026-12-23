//
// Endpoints+Uploads.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension Endpoint where Response == Attachment {
    /// Uploads a picture to attach to a ledger entry.
    static func uploadFile(_ image: UploadImage, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/files",
                 body: .multipart(MultipartForm(file: image.formFile)))
    }
}

extension Endpoint where Response == [Receipt] {
    /// One page of receipts, newest first. Without the sort the server lists the oldest first.
    static func receipts(page: Int, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/snapclerk", query: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "order", value: "SnapClerkId"),
            URLQueryItem(name: "sort", value: "desc"),
        ])
    }
}

extension Endpoint where Response == Receipt {
    /// Sends a receipt photo for processing. The server wants names, not ids, for the category and labels.
    static func createReceipt(_ upload: ReceiptUpload, accountID: Int) -> Endpoint {
        let fields: [(name: String, value: String)] = [
            ("note", upload.note),
            ("labels", upload.labels.joined(separator: ", ")),
            ("category", upload.category),
            ("lat", upload.coordinate.map { String($0.latitude) } ?? "0"),
            ("lon", upload.coordinate.map { String($0.longitude) } ?? "0"),
        ]
        return Endpoint(method: .post, path: "/api/v3/\(accountID)/snapclerk",
                        body: .multipart(MultipartForm(fields: fields, file: upload.image.formFile)))
    }
}
