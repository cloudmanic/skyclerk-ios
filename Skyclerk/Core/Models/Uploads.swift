import Foundation

/// A photo ready to send: an upright JPEG no wider than 1200 pixels.
struct UploadImage: Sendable, Equatable {
    var jpeg: Data
    var name: String

    /// Names the file the way the hybrid does, which the back office recognizes as coming from the phone.
    init(jpeg: Data, takenAt: Date = Date()) {
        self.jpeg = jpeg
        name = "sc-mobile-\(Int(takenAt.timeIntervalSince1970 * 1000)).jpeg"
    }

    /// The multipart part. The server only accepts a field called "file".
    var formFile: MultipartForm.File {
        MultipartForm.File(field: "file", name: name, contentType: "image/jpeg", data: jpeg)
    }
}

/// A file the user chose, sent unchanged under its own name.
struct UploadFile: Sendable, Equatable {
    /// The server refuses anything larger.
    static let maxBytes = 50_000_000

    let name: String
    let contentType: String
    let data: Data

    var isPDF: Bool { contentType == "application/pdf" }

    /// Takes a file if the server will. It throws the server's own errors, so a large upload is not sent for nothing.
    init(data: Data, name: String) throws(APIError) {
        guard data.count <= Self.maxBytes else { throw Self.refusal("We have a 50MB upload limit.") }
        guard let type = Self.contentType(of: data) else {
            throw Self.refusal("We only allow image and pdf files to be uploaded.")
        }
        self.data = data
        self.name = name.isEmpty ? "file.\(type.split(separator: "/")[1])" : name
        contentType = type
    }

    /// Wraps a prepared photo.
    init(_ image: UploadImage) {
        data = image.jpeg
        name = image.name
        contentType = "image/jpeg"
    }

    /// The multipart part. The server only accepts a field called "file".
    var formFile: MultipartForm.File {
        MultipartForm.File(field: "file", name: name, contentType: contentType, data: data)
    }

    /// Reads the type from the first bytes, as the server does; the name's ending can be wrong.
    private static func contentType(of data: Data) -> String? {
        let signatures: [(bytes: [UInt8], type: String)] = [
            ([0xFF, 0xD8, 0xFF], "image/jpeg"), ([0x89, 0x50, 0x4E, 0x47], "image/png"),
            (Array("GIF8".utf8), "image/gif"), (Array("%PDF".utf8), "application/pdf"),
        ]
        return signatures.first { data.starts(with: $0.bytes) }?.type
    }

    /// An error in the shape the server uses for a refused file.
    private static func refusal(_ text: String) -> APIError {
        .server(status: 400, message: nil, fields: ["file": text])
    }
}

/// Everything the user fills in to send a receipt.
struct ReceiptUpload: Sendable, Equatable {
    var file: UploadFile
    var note: String
    /// The category's name, or empty.
    var category: String
    /// Label names.
    var labels: [String]
    var coordinate: Coordinate?

    /// Sends a photo, an image file or a PDF.
    init(file: UploadFile, note: String, category: String, labels: [String], coordinate: Coordinate? = nil) {
        self.file = file
        self.note = note
        self.category = category
        self.labels = labels
        self.coordinate = coordinate
    }

    /// Sends a prepared photo.
    init(image: UploadImage, note: String, category: String, labels: [String], coordinate: Coordinate? = nil) {
        self.init(file: UploadFile(image), note: note, category: category, labels: labels, coordinate: coordinate)
    }
}
