import Foundation

/// A company or person money moves to or from.
struct Contact: Decodable, Sendable, Equatable, Identifiable, Hashable {
    var id: Int
    /// The company name. Empty for a person without one.
    var name: String
    var firstName: String
    var lastName: String
    var email: String
    var phone = ""
    var fax = ""
    var website = ""
    var accountNumber = ""
    var address = ""
    var city = ""
    var state = ""
    var zip = ""
    var country = ""
    var twitter = ""
    var facebook = ""
    var linkedin = ""
    /// The picture. The link stops working after five minutes.
    var avatarURL: URL?

    /// The company name, or the person's name when there is none.
    var displayName: String { name.isEmpty ? personName : name }

    /// "First Last", without stray spaces when a part is missing.
    var personName: String { [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ") }

    enum CodingKeys: String, CodingKey {
        case id, name, email, phone, fax, website, address, city, state, zip, country, twitter, facebook, linkedin
        case firstName = "first_name"
        case lastName = "last_name"
        case accountNumber = "account_number"
        case avatarURL = "avatar_url"
    }

    /// Creates a contact directly. An id of 0 means the server should find or create it by name.
    init(id: Int, name: String, firstName: String = "", lastName: String = "", email: String = "") {
        self.id = id
        self.name = name
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.value(.id, default: 0)
        name = try values.value(.name, default: "")
        firstName = try values.value(.firstName, default: "")
        lastName = try values.value(.lastName, default: "")
        email = try values.value(.email, default: "")
        phone = try values.value(.phone, default: "")
        fax = try values.value(.fax, default: "")
        website = try values.value(.website, default: "")
        accountNumber = try values.value(.accountNumber, default: "")
        address = try values.value(.address, default: "")
        city = try values.value(.city, default: "")
        state = try values.value(.state, default: "")
        zip = try values.value(.zip, default: "")
        country = try values.value(.country, default: "")
        twitter = try values.value(.twitter, default: "")
        facebook = try values.value(.facebook, default: "")
        linkedin = try values.value(.linkedin, default: "")
        avatarURL = URL(string: try values.value(.avatarURL, default: ""))
    }
}

/// Body for creating or updating a contact. It always carries every field, because an update empties the ones left out.
struct ContactRequest: Encodable, Sendable, Equatable {
    var contact: Contact
    var accountID: Int

    private enum AccountKey: String, CodingKey { case accountID = "account_id" }

    /// Writes everything but the picture, which the server makes itself.
    func encode(to encoder: Encoder) throws {
        var account = encoder.container(keyedBy: AccountKey.self)
        try account.encode(accountID, forKey: .accountID)
        var values = encoder.container(keyedBy: Contact.CodingKeys.self)
        try values.encode(contact.id, forKey: .id)
        try values.encode(contact.name, forKey: .name)
        try values.encode(contact.firstName, forKey: .firstName)
        try values.encode(contact.lastName, forKey: .lastName)
        try values.encode(contact.email, forKey: .email)
        try values.encode(contact.phone, forKey: .phone)
        try values.encode(contact.fax, forKey: .fax)
        try values.encode(contact.website, forKey: .website)
        try values.encode(contact.accountNumber, forKey: .accountNumber)
        try values.encode(contact.address, forKey: .address)
        try values.encode(contact.city, forKey: .city)
        try values.encode(contact.state, forKey: .state)
        try values.encode(contact.zip, forKey: .zip)
        try values.encode(contact.country, forKey: .country)
        try values.encode(contact.twitter, forKey: .twitter)
        try values.encode(contact.facebook, forKey: .facebook)
        try values.encode(contact.linkedin, forKey: .linkedin)
    }
}
