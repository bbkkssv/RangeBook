// Loads the bundled firearm catalog once for offline form suggestions.

import Foundation

// Keep catalog loading separate from user data and avoid extra storage layers.
enum FirearmPresetStore {
    // A missing or unreadable catalog simply leaves manual entry available.
    static let presets: [FirearmPreset] = {
        guard let url = Bundle.main.url(forResource: "FirearmPresets", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let catalog = try? JSONDecoder().decode(FirearmPresetCatalog.self, from: data),
            catalog.schemaVersion == 1
        else { return [] }

        // Sort manufacturers first, then models, with the ID breaking any remaining ties.
        return catalog.presets.sorted { first, second in
            let manufacturerOrder = first.manufacturer.localizedStandardCompare(second.manufacturer)
            if manufacturerOrder != .orderedSame { return manufacturerOrder == .orderedAscending }
            let modelOrder = first.modelName.localizedStandardCompare(second.modelName)
            if modelOrder != .orderedSame { return modelOrder == .orderedAscending }
            return first.presetID < second.presetID
        }
    }()
}
