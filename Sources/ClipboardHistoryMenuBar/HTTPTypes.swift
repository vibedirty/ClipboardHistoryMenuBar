import Foundation

struct WebHistoryItemPayload: Encodable {
    let id: String
    let kind: String
    let title: String
    let detail: String
    let textContent: String?
    let updatedAt: String
    let imageURL: String?
    let isFavorite: Bool

    init(item: ClipboardHistoryItem) {
        id = item.id.uuidString
        kind = item.kind.rawValue
        title = item.displayTitle
        detail = item.displayDetail
        textContent = item.kind == .text ? item.trimmedTextContent : nil
        updatedAt = item.updatedAt.formatted(.relative(presentation: .named))
        imageURL = item.imageFileName.map { "/api/images/\($0)" }
        isFavorite = item.isFavorite
    }
}

struct HTTPRequest {
    let method: String
    let target: String
    let path: String
    let headers: [String: String]
    let body: Data
}

struct HTTPResponse {
    let statusCode: Int
    let reasonPhrase: String
    let contentType: String
    let body: Data
    let headers: [String: String]

    init(
        statusCode: Int,
        reasonPhrase: String,
        contentType: String,
        body: Data = Data(),
        headers: [String: String] = [:]
    ) {
        self.statusCode = statusCode
        self.reasonPhrase = reasonPhrase
        self.contentType = contentType
        self.body = body
        self.headers = headers
    }

    static func html(_ html: String, statusCode: Int = 200, headers: [String: String] = [:]) -> HTTPResponse {
        HTTPResponse(
            statusCode: statusCode,
            reasonPhrase: reasonPhrase(for: statusCode),
            contentType: "text/html; charset=utf-8",
            body: Data(html.utf8),
            headers: headers
        )
    }

    static func json<T: Encodable>(_ value: T, statusCode: Int = 200, headers: [String: String] = [:]) -> HTTPResponse {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = (try? encoder.encode(value)) ?? Data("{}".utf8)
        return HTTPResponse(
            statusCode: statusCode,
            reasonPhrase: reasonPhrase(for: statusCode),
            contentType: "application/json; charset=utf-8",
            body: data,
            headers: headers
        )
    }

    static func plainText(_ text: String, statusCode: Int, headers: [String: String] = [:]) -> HTTPResponse {
        HTTPResponse(
            statusCode: statusCode,
            reasonPhrase: reasonPhrase(for: statusCode),
            contentType: "text/plain; charset=utf-8",
            body: Data(text.utf8),
            headers: headers
        )
    }

    static func png(_ data: Data) -> HTTPResponse {
        HTTPResponse(
            statusCode: 200,
            reasonPhrase: "OK",
            contentType: "image/png",
            body: data
        )
    }

    static func redirect(to location: String, headers: [String: String] = [:]) -> HTTPResponse {
        var mergedHeaders = headers
        mergedHeaders["Location"] = location
        return HTTPResponse(
            statusCode: 303,
            reasonPhrase: "See Other",
            contentType: "text/plain; charset=utf-8",
            body: Data("Redirecting".utf8),
            headers: mergedHeaders
        )
    }

    private static func reasonPhrase(for statusCode: Int) -> String {
        switch statusCode {
        case 200: return "OK"
        case 201: return "Created"
        case 303: return "See Other"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 404: return "Not Found"
        case 405: return "Method Not Allowed"
        case 413: return "Payload Too Large"
        case 415: return "Unsupported Media Type"
        case 500: return "Internal Server Error"
        default: return "HTTP Response"
        }
    }
}

enum RequestParseResult {
    case incomplete
    case invalid
    case request(HTTPRequest)
}

struct RemoteTextSubmission: Decodable {
    let text: String
}

struct RemoteImageSubmission: Decodable {
    let fileName: String
    let mimeType: String
    let base64Data: String
}

struct RemoteDeleteSubmission: Decodable {
    let id: String
}

struct RemoteFavoriteSubmission: Decodable {
    let id: String
    let isFavorite: Bool
}

extension String {
    var htmlEscaped: String {
        replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
