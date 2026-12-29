import Foundation

/// A receipt sent to Snap!Clerk.
struct Receipt: Decodable, Sendable, Equatable, Identifiable {
    /// How far the receipt has come. Raw values are the server's.
    enum State: String, Sendable {
        case pending = "Pending"
        case processed = "Processed"
        case rejected = "Rejected"
    }

    var id: Int
    var createdAt: Date
    var status: String
    /// Empty until the receipt is processed.
    var contact: String
    var category: String
    var file: Attachment
    /// Negative like every expense, and 0 until the receipt is processed.
    var amount: Decimal = 0
    var labels: [String] = []
    var note = ""
    var coordinate: Coordinate?
    /// The entry made from the receipt, once there is one.
    var ledgerID: Int?
    var processedAt: Date?
    var addedByID = 0
    /// The photo itself, only on the row shown while it uploads.
    var localImage: Data?

    /// The status as a value to switch over. Anything unknown counts as pending.
    var state: State { State(rawValue: status) ?? .pending }

    enum CodingKeys: String, CodingKey {
        case id, status, contact, category, file, amount, labels, note, lat, lon
        case createdAt = "created_at"
        case processedAt = "processed_at"
        case ledgerID = "ledger_id"
        case addedByID = "added_by_id"
    }

    /// Creates a receipt directly, for the row shown while uploading, sample data and tests.
    init(id: Int, createdAt: Date, status: String, contact: String, category: String,
         file: Attachment = Attachment(id: 0), localImage: Data? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.status = status
        self.contact = contact
        self.category = category
        self.file = file
        self.localImage = localImage
    }

    /// Tolerates missing optional fields. Labels are one text with commas, the position is text too, and 0 stands for "none".
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        createdAt = try values.value(.createdAt, default: Date())
        status = try values.value(.status, default: "")
        contact = try values.value(.contact, default: "")
        category = try values.value(.category, default: "")
        file = try values.value(.file, default: Attachment(id: 0))
        amount = try values.cents(.amount)
        labels = try values.value(.labels, default: "").split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        note = try values.value(.note, default: "")
        if let latitude = values.degrees(.lat), let longitude = values.degrees(.lon), longitude != 0 {
            coordinate = Coordinate(latitude: latitude, longitude: longitude)
        }
        let entry = try values.value(.ledgerID, default: 0)
        ledgerID = entry == 0 ? nil : entry
        processedAt = try values.setDate(.processedAt)
        addedByID = try values.value(.addedByID, default: 0)
    }
}

private extension KeyedDecodingContainer {
    /// Reads half a position written as text or as a number. A position is never worth losing the receipt for.
    func degrees(_ key: Key) -> Double? {
        (try? decode(String.self, forKey: key)).flatMap(Double.init) ?? (try? decode(Double.self, forKey: key))
    }
}

/// How many receipts the account has sent this calendar month.
struct ReceiptUsage: Decodable, Sendable, Equatable {
    /// What the subscription includes each month. The server does not send it.
    static let monthlyLimit = 100

    var count: Int
}
