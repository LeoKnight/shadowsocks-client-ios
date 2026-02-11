import Foundation
import SwiftData
import Observation
import UIKit

@Observable
final class ServerStore {
    var selectedServerID: UUID?
    var isLoading = false
    var errorMessage: String?

    init() {
        if let idString = AppConstants.sharedDefaults.string(forKey: AppConstants.Keys.selectedServerID) {
            selectedServerID = UUID(uuidString: idString)
        }
    }

    func selectServer(_ server: ServerConfig, context: ModelContext) {
        selectedServerID = server.id
        AppConstants.sharedDefaults.set(server.id.uuidString, forKey: AppConstants.Keys.selectedServerID)

        // Update the active config
        do {
            let config = ConfigGenerator.generate(for: server)
            let data = try JSONEncoder().encode(config)
            try data.write(to: AppConstants.configFileURL)
        } catch {
            errorMessage = "Config generation failed: \(error.localizedDescription)"
        }
    }

    func importFromClipboard(context: ModelContext) -> Bool {
        guard let clipboard = UIPasteboard.general.string else { return false }

        // Try to parse multiple links (one per line)
        let lines = clipboard.components(separatedBy: .newlines).filter { !$0.isEmpty }
        var imported = 0

        for line in lines {
            if let server = ShareLinkParser.parse(line.trimmingCharacters(in: .whitespaces)) {
                context.insert(server)
                imported += 1
            }
        }

        if imported > 0 {
            try? context.save()
        }

        return imported > 0
    }
}
