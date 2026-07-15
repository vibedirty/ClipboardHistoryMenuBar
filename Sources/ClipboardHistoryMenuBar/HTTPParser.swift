import Foundation

extension LANWebServer {
    static func parseRequest(from data: Data) -> RequestParseResult {
        let separator = Data("\r\n\r\n".utf8)
        guard let headerRange = data.range(of: separator) else {
            return .incomplete
        }

        let headerData = data[..<headerRange.lowerBound]
        let bodyData = data[headerRange.upperBound...]

        guard let headerString = String(data: headerData, encoding: .utf8) else {
            return .invalid
        }

        let headerLines = headerString.components(separatedBy: "\r\n")
        guard let requestLine = headerLines.first else {
            return .invalid
        }

        let requestParts = requestLine.split(separator: " ")
        guard requestParts.count >= 2 else {
            return .invalid
        }

        var headers: [String: String] = [:]
        for line in headerLines.dropFirst() {
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let key = parts[0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            headers[key] = value
        }

        let contentLength = Int(headers["content-length"] ?? "0") ?? 0
        guard bodyData.count >= contentLength else {
            return .incomplete
        }

        let body = Data(bodyData.prefix(contentLength))
        let target = String(requestParts[1])
        let path = URLComponents(string: target)?.path ?? target

        return .request(
            HTTPRequest(
                method: String(requestParts[0]).uppercased(),
                target: target,
                path: path,
                headers: headers,
                body: body
            )
        )
    }

    static func formURLEncodedBody(_ data: Data) -> [String: String] {
        guard let body = String(data: data, encoding: .utf8) else { return [:] }

        return body
            .split(separator: "&")
            .reduce(into: [:]) { partialResult, pair in
                let components = pair.split(separator: "=", maxSplits: 1).map(String.init)
                guard let key = components.first else { return }
                let value = components.count > 1 ? components[1] : ""
                partialResult[key.removingPercentEncoding ?? key] = value
                    .replacingOccurrences(of: "+", with: " ")
                    .removingPercentEncoding ?? value
            }
    }

    static func cookieValue(named name: String, in header: String?) -> String? {
        guard let header else { return nil }

        return header
            .split(separator: ";")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { $0.hasPrefix("\(name)=") })?
            .split(separator: "=", maxSplits: 1)
            .last
            .map(String.init)
    }
}
