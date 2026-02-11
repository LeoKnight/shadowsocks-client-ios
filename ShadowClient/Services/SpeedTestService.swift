import Foundation
import Network

enum SpeedTestService {

    /// TCP ping to test latency (returns milliseconds, 0 = timeout, -1 = error)
    static func testLatency(host: String, port: Int, timeout: TimeInterval = 5) async -> Int {
        let startTime = CFAbsoluteTimeGetCurrent()

        return await withCheckedContinuation { continuation in
            let connection = NWConnection(
                host: NWEndpoint.Host(host),
                port: NWEndpoint.Port(integerLiteral: UInt16(port)),
                using: .tcp
            )

            var completed = false
            let timeoutItem = DispatchWorkItem {
                guard !completed else { return }
                completed = true
                connection.cancel()
                continuation.resume(returning: 0) // timeout
            }

            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timeoutItem)

            connection.stateUpdateHandler = { state in
                guard !completed else { return }

                switch state {
                case .ready:
                    completed = true
                    timeoutItem.cancel()
                    let elapsed = CFAbsoluteTimeGetCurrent() - startTime
                    let ms = Int(elapsed * 1000)
                    connection.cancel()
                    continuation.resume(returning: max(1, ms))

                case .failed:
                    completed = true
                    timeoutItem.cancel()
                    connection.cancel()
                    continuation.resume(returning: 0)

                case .cancelled:
                    if !completed {
                        completed = true
                        timeoutItem.cancel()
                        continuation.resume(returning: 0)
                    }

                default:
                    break
                }
            }

            connection.start(queue: .global())
        }
    }

    /// Test latency with multiple attempts and return average
    static func testLatencyAverage(host: String, port: Int, attempts: Int = 3) async -> Int {
        var results: [Int] = []

        for _ in 0..<attempts {
            let latency = await testLatency(host: host, port: port)
            if latency > 0 {
                results.append(latency)
            }
            // Small delay between tests
            try? await Task.sleep(for: .milliseconds(200))
        }

        guard !results.isEmpty else { return 0 }
        return results.reduce(0, +) / results.count
    }
}
