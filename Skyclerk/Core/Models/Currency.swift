//
// Currency.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A currency an account can use. The locale goes with it and decides how amounts are written.
struct Currency: Sendable, Equatable, Hashable, Identifiable {
    var code: String
    var locale: String
    var name: String

    var id: String { code }

    /// The choices of the web app, sorted by name. Both apps have to offer the same pairs of currency and locale.
    static let all: [Currency] = table.split(separator: "\n").map { line in
        let parts = line.split(separator: " ", maxSplits: 2).map(String.init)
        return Currency(code: parts[0], locale: parts[1], name: parts[2])
    }.sorted { $0.name < $1.name }

    /// Finds a currency by its code.
    static func named(_ code: String) -> Currency? { all.first { $0.code == code } }

    /// Code, locale and name on each line.
    private static let table = """
    AED ar-AE Arab Emirates Dirham
    AFN ps-AF Afghanistan Afghani
    ALL sq-AL Albanian Lek
    AMD hy-AM Armenian Dram
    ANG nl-CW Netherlands Antillean Guilder
    AOA ln-AO Angolan Kwanza
    ARS es-AR Argentine Peso
    AUD en-AU Australian Dollar
    AWG nl-AW Aruban Guilder
    AZN az-Cyrl-AZ Azerbaijan New Manat
    BAM bs-Cyrl-BA Marka
    BBD en-BB Barbados Dollar
    BDT bn-BD Bangladeshi Taka
    BGN bg-BG Bulgarian Lev
    BHD ar-BH Bahraini Dinar
    BIF rn-BI Burundi Franc
    BMD en-BM Bermudian Dollar
    BND ms-Latn-BN Brunei Dollar
    BOB es-BO Boliviano
    BRL pt-BR Brazilian Real
    BSD en-BS Bahamian Dollar
    BTN dz-BT Bhutan Ngultrum
    BWP en-BW Botswana Pula
    BYR ru-BY Belarussian Ruble
    BZD en-BZ Belize Dollar
    CAD en-CA Canadian Dollar
    CDF lu-CD Congo/Kinshasa Franc
    CHF rm-CH Swiss Franc
    CLP es-CL Chilean Peso
    CNY ii-CN Yuan Renminbi
    COP es-CO Colombian Peso
    CRC es-CR Costa Rican Colon
    CUP es-CU Cuban Peso
    CVE pt-CV Cape Verde Escudo
    CZK en-CZ Czech Koruna
    DJF ar-DJ Djibouti Franc
    DKK da-DK Danish Krone
    DOP es-DO Dominican Peso
    DZD kab-DZ Algerian Dinar
    EGP ar-EG Egyptian Pound
    ERN ar-ER Eritrean Nakfa
    ETB om-ET Ethiopian Birr
    EUR en-DE Euro
    FJD en-FJ Fiji Dollar
    FKP en-FK Falkland Islands Pound
    GBP en-GB Pound Sterling
    GEL ka-GE Georgian Lari
    GHS ak-GH Ghanaian Cedi
    GGP en-GG Guernsey Pound
    GIP en-GI Gibraltar Pound
    GMD en-GM Gambian Dalasi
    GNF fr-GN Guinea Franc
    GTQ es-GT Guatemalan Quetzal
    GYD en-GY Guyana Dollar
    HKD zh-Hans-HK Hong Kong Dollar
    HNL es-HN Honduran Lempira
    HRK hr-HR Croatian Kuna
    HTG fr-HT Haitian Gourde
    HUF en-HU Hungarian Forint
    IDR id-ID Indonesian Rupiah
    ILS ar-IL Israeli New Shekel
    INR kok-IN Indian Rupee
    IQD ar-IQ Iraqi Dinar
    IRR fa-IR Iranian Rial
    ISK en-IS Iceland Krona
    JMD en-JM Jamaican Dollar
    JOD ar-JO Jordanian Dinar
    JPY ja-JP Japanese Yen
    KES saq-KE Kenyan Shilling
    KGS ru-KG Som
    KHR km-KH Kampuchean Riel
    KMF ar-KM Comoros Franc
    KPW ko-KP North Korean Won
    KRW ko-KR Korean Won
    KWD ar-KW Kuwaiti Dinar
    KYD en-KY Cayman Islands Dollar
    KZT kk-Cyrl-KZ Kazakhstan Tenge
    LAK lo-LA Lao Kip
    LBP ar-LB Lebanese Pound
    LKR ta-LK Sri Lanka Rupee
    LRD vai-Latn-LR Liberian Dollar
    LSL en-LS Lesotho loti
    LTL en-LT Lithuanian Litas
    LVL en-LV Latvian Lats
    LYD ar-LY Libyan Dinar
    MAD ar-MA Moroccan Dirham
    MDL ru-MD Moldovan Leu
    MGA mg-MG Malagasy Ariary
    MKD sq-MK Denar
    MMK my-MM Myanmar Kyat
    MNT mn-Cyrl-MN Mongolian Tugrik
    MOP zh-Hant-MO Macau Pataca
    MRO ar-MR Mauritanian Ouguiya
    MUR en-MU Mauritius Rupee
    MWK en-MW Malawi Kwacha
    MXN es-MX Mexican Nuevo Peso
    MYR ms-Latn-MY Malaysian Ringgit
    MZN mgh-MZ Mozambique Metical
    NAD naq-NA Namibian Dollar
    NGN ha-Latn-NG Nigerian Naira
    NIO es-NI Nicaraguan Cordoba Oro
    NOK nn-NO Norwegian Krone
    NPR ne-NP Nepalese Rupee
    NZD en-NZ New Zealand Dollar
    OMR ar-OM Omani Rial
    PAB es-PA Panamanian Balboa
    PEN es-PE Peruvian Nuevo Sol
    PGK en-PG Papua New Guinea Kina
    PHP es-PH Philippine Peso
    PKR pa-Arab-PK Pakistan Rupee
    PLN en-PL Polish Zloty
    PYG es-PY Paraguay Guarani
    QAR ar-QA Qatari Rial
    RON en-RO Romanian New Leu
    RSD sr-Latn-RS Dinar
    RUB ru-RU Russian Ruble
    RWF rw-RW Rwanda Franc
    SAR ar-SA Saudi Riyal
    SBD en-SB Solomon Islands Dollar
    SCR en-SC Seychelles Rupee
    SDG ar-SD Sudanese Pound
    SEK sv-SE Swedish Krona
    SGD ms-Latn-SG Singapore Dollar
    SHP en-SH Saint Helena Pound
    SLL en-SL Sierra Leone Leone
    SOS ar-SO Somali Shilling
    SRD nl-SR Surinam Dollar
    STD pt-ST Dobra
    SYP ar-SY Syrian Pound
    SZL en-SZ Swaziland Lilangeni
    THB th-TH Thai Baht
    TJS tg-Cyrl-TJ Tajik Somoni
    TMT tk-Latn-TM Manat
    TND ar-TN Tunisian Dollar
    TOP to-TO Tongan Pa'anga
    TRY tr-TR Turkish Lira
    TTD en-TT Trinidad and Tobago Dollar
    TWD zh-Hant-TW Taiwan Dollar
    TZS sw-TZ Tanzanian Shilling
    UAH ru-UA Ukraine Hryvnia
    UGX teo-UG Uganda Shilling
    USD en-US United States Dollar
    UYU es-UY Uruguayan Peso
    UZS uz-Cyrl-UZ Uzbekistan Sum
    VEF es-VE Venezuelan Bolivar
    VND vi-VN Vietnamese Dong
    VUV en-VU Vanuatu Vatu
    WST en-WS Samoan Tala
    YER ar-YE Yemeni Rial
    ZAR en-LS South African Rand
    ZMW af-ZA Zambian Kwacha
    """
}
