import Foundation

/// IPC message types for communication between App and Extension
enum IPCMessage: Codable {
    case getStatus
    case getTraffic
    case reloadConfig
    case stopTunnel

    // Responses
    case statusResponse(IPCStatus)
    case trafficResponse(IPCTraffic)
    case ack
    case error(String)
}

struct IPCStatus: Codable {
    var isRunning: Bool
    var uptimeSeconds: Int
    var serverAddress: String
    var protocolType: String
}

struct IPCTraffic: Codable {
    var uploadBytes: Int64
    var downloadBytes: Int64
    var uploadSpeed: Int64
    var downloadSpeed: Int64
    var connectionCount: Int
}

enum IPCService {

    static func encode(_ message: IPCMessage) -> Data? {
        try? JSONEncoder().encode(message)
    }

    static func decode(_ data: Data) -> IPCMessage? {
        try? JSONDecoder().decode(IPCMessage.self, from: data)
    }

    /// Send a message to the extension and get a response
    static func send(_ message: IPCMessage) async -> IPCMessage? {
        guard let data = encode(message) else { return nil }

        do {
            let responseData = try await VPNManager.shared.sendMessage(data)
            guard let responseData else { return nil }
            return decode(responseData)
        } catch {
            print("[IPC] Send failed: \(error)")
            return nil
        }
    }
}
