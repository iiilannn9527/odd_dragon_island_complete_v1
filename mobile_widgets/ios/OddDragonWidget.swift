import WidgetKit
import SwiftUI

struct DragonWidgetState: Codable {
    let schema_version: Int
    let updated_utc: Int
    let active_dragon_id: String
    let rig_id: String
    let is_shiny: Bool
    let stage: Int
    let mood: String
    let hatch_ready_utc: Int
    let relic_count: Int
    let frame_prefix: String
}

struct DragonEntry: TimelineEntry {
    let date: Date
    let state: DragonWidgetState
}

struct DragonTimelineProvider: TimelineProvider {
    private func loadSharedState() -> DragonWidgetState {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.odddragon.island")?
            .appendingPathComponent("widget_state.json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(DragonWidgetState.self, from: data) {
            return decoded
        }
        return DragonWidgetState(schema_version: 1, updated_utc: 0, active_dragon_id: "DRG_01", rig_id: "rig_biped", is_shiny: false, stage: 1, mood: "happy", hatch_ready_utc: 0, relic_count: 0, frame_prefix: "drg_01_s1_def")
    }

    func placeholder(in context: Context) -> DragonEntry { DragonEntry(date: Date(), state: loadSharedState()) }
    func getSnapshot(in context: Context, completion: @escaping (DragonEntry) -> Void) { completion(placeholder(in: context)) }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DragonEntry>) -> Void) {
        let state = loadSharedState()
        let now = Date()
        let nextRefresh = max(now.addingTimeInterval(1800), Date(timeIntervalSince1970: TimeInterval(state.hatch_ready_utc)))
        let entries = [DragonEntry(date: now, state: state)]
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }
}
