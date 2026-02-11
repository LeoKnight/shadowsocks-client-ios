import Foundation

enum SubscriptionFetcher {

    enum SubscriptionError: LocalizedError {
        case invalidURL
        case networkError(String)
        case parseError
        case noServers

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid subscription URL"
            case .networkError(let msg): return "Network error: \(msg)"
            case .parseError: return "Failed to parse subscription content"
            case .noServers: return "No servers found in subscription"
            }
        }
    }

    /// Fetch and parse subscription URL
    static func fetch(url: String, subscriptionId: UUID) async throws -> [ServerConfig] {
        guard let url = URL(string: url) else {
            throw SubscriptionError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("ShadowClient/1.0", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SubscriptionError.networkError("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        }

        guard let content = String(data: data, encoding: .utf8) else {
            throw SubscriptionError.parseError
        }

        // Try to decode as base64
        let decoded: String
        if let base64Decoded = decodeBase64(content.trimmingCharacters(in: .whitespacesAndNewlines)) {
            decoded = base64Decoded
        } else {
            decoded = content
        }

        // Parse each line as a share link
        let lines = decoded.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var servers: [ServerConfig] = []
        for line in lines {
            if let server = ShareLinkParser.parse(line) {
                server.subscriptionId = subscriptionId
                servers.append(server)
            }
        }

        if servers.isEmpty {
            throw SubscriptionError.noServers
        }

        return servers
    }

    private static func decodeBase64(_ str: String) -> String? {
        var base64 = str
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
}
