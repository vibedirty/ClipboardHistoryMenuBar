import Foundation

enum ClipboardHistoryKind: String, Codable {
    case text
    case image
}

enum ClipboardHistorySource: String, Codable {
    case localClipboard
    case remoteWeb

    var title: String {
        switch self {
        case .localClipboard:
            return "本机复制"
        case .remoteWeb:
            return "网页添加"
        }
    }
}

struct ClipboardHistoryItem: Codable, Identifiable, Equatable {
    let id: UUID
    var kind: ClipboardHistoryKind
    var source: ClipboardHistorySource
    var textContent: String?
    var imageFileName: String?
    var imageWidth: Double?
    var imageHeight: Double?
    var imageFileSizeBytes: Int?
    var fingerprint: String
    var updatedAt: Date
    var isFavorite: Bool

    init(
        id: UUID = UUID(),
        kind: ClipboardHistoryKind,
        source: ClipboardHistorySource = .localClipboard,
        textContent: String? = nil,
        imageFileName: String? = nil,
        imageWidth: Double? = nil,
        imageHeight: Double? = nil,
        imageFileSizeBytes: Int? = nil,
        fingerprint: String,
        updatedAt: Date = .now,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.source = source
        self.textContent = textContent
        self.imageFileName = imageFileName
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.imageFileSizeBytes = imageFileSizeBytes
        self.fingerprint = fingerprint
        self.updatedAt = updatedAt
        self.isFavorite = isFavorite
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        if let kind = try container.decodeIfPresent(ClipboardHistoryKind.self, forKey: .kind) {
            id = try container.decode(UUID.self, forKey: .id)
            self.kind = kind
            source = try container.decodeIfPresent(ClipboardHistorySource.self, forKey: .source) ?? .localClipboard
            textContent = try container.decodeIfPresent(String.self, forKey: .textContent)
            imageFileName = try container.decodeIfPresent(String.self, forKey: .imageFileName)
            imageWidth = try container.decodeIfPresent(Double.self, forKey: .imageWidth)
            imageHeight = try container.decodeIfPresent(Double.self, forKey: .imageHeight)
            imageFileSizeBytes = try container.decodeIfPresent(Int.self, forKey: .imageFileSizeBytes)
            fingerprint = try container.decode(String.self, forKey: .fingerprint)
            updatedAt = try container.decode(Date.self, forKey: .updatedAt)
            isFavorite = try container.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
            return
        }

        let legacyContent = try container.decode(String.self, forKey: .content)
        let trimmed = legacyContent.trimmingCharacters(in: .whitespacesAndNewlines)

        id = try container.decode(UUID.self, forKey: .id)
        kind = .text
        source = .localClipboard
        textContent = trimmed
        imageFileName = nil
        imageWidth = nil
        imageHeight = nil
        imageFileSizeBytes = nil
        fingerprint = trimmed
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        isFavorite = false
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encode(source, forKey: .source)
        try container.encodeIfPresent(textContent, forKey: .textContent)
        try container.encodeIfPresent(imageFileName, forKey: .imageFileName)
        try container.encodeIfPresent(imageWidth, forKey: .imageWidth)
        try container.encodeIfPresent(imageHeight, forKey: .imageHeight)
        try container.encodeIfPresent(imageFileSizeBytes, forKey: .imageFileSizeBytes)
        try container.encode(fingerprint, forKey: .fingerprint)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(isFavorite, forKey: .isFavorite)
    }

    var displayTitle: String {
        switch kind {
        case .text:
            let collapsed = trimmedTextContent
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: " ")

            return collapsed.isEmpty ? "空白文本" : collapsed
        case .image:
            if let imageWidth, let imageHeight {
                return "图片 \(Int(imageWidth))×\(Int(imageHeight))"
            }
            return "图片"
        }
    }

    var displayDetail: String {
        switch kind {
        case .text:
            return trimmedTextContent
        case .image:
            let metadata = imageMetadataParts
            return metadata.isEmpty ? "图片" : metadata.joined(separator: " · ")
        }
    }

    var trimmedTextContent: String {
        (textContent ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var imageMetadataParts: [String] {
        var parts: [String] = []
        if let imageWidth, let imageHeight {
            parts.append("\(Int(imageWidth))×\(Int(imageHeight))")
        }
        if let imageFileSizeBytes {
            parts.append(Self.formattedFileSize(bytes: imageFileSizeBytes))
        }
        return parts
    }

    private static func formattedFileSize(bytes: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case kind
        case source
        case textContent
        case imageFileName
        case imageWidth
        case imageHeight
        case imageFileSizeBytes
        case fingerprint
        case updatedAt
        case isFavorite
        case content
    }
}
