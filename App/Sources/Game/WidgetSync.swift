import Foundation
import WidgetKit
import ActivityKit
import MeowtownCore

/// Keeps the widgets and the walk Live Activity in step with the game.
@MainActor
enum WidgetSync {
    static func snapshot(from game: GameStore) -> WidgetSnapshot? {
        guard let player = game.player else { return nil }
        let next = game.nextFind
        return WidgetSnapshot(catName: player.catName, coatRaw: player.coatRaw, roomRaw: game.mochiRoom.rawValue,
                              isEvening: game.isEvening, steps: game.today.total, goal: game.goal.target,
                              nextFindSteps: next?.steps, nextFindName: next?.reward?.displayName,
                              visitorName: nil, updated: Date(),
                              outfitsRaw: player.outfitsWorn.map(\.rawValue),
                              furnitureRaw: game.mochiRoom == .livingRoom ? game.placedFurniture.map(\.rawValue) : [],
                              wallRaw: player.wallRaw,
                              shelfRaw: game.shelfKinds.map(\.rawValue).sorted())
    }

    static func activityState(from game: GameStore) -> WalkActivityAttributes.ContentState {
        let next = game.nextFind
        return WalkActivityAttributes.ContentState(steps: game.today.total, goal: game.goal.target,
                                                   nextFindSteps: next?.steps, nextFindName: next?.reward?.displayName,
                                                   isRunning: game.isRunningNow, updatedAt: Date())
    }

    static func update(from game: GameStore) {
        guard let player = game.player, let snapshot = snapshot(from: game) else { return }
        // Always keep the time fresh; ask the widgets to redraw when something they show changed,
        // or the time they show is more than a few minutes old (reloads are rationed by iOS).
        let old = SnapshotStore.load()
        var same = old
        same?.updated = snapshot.updated
        let stale = old.map { snapshot.updated.timeIntervalSince($0.updated) > 5 * 60 } ?? true
        SnapshotStore.save(snapshot)
        if same != snapshot || stale {
            WidgetCenter.shared.reloadAllTimelines()
        }
        updateActivity(game: game, player: player)
    }

    private static func updateActivity(game: GameStore, player: Player) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, player.walkActivityEnabled else {
            endAll()
            return
        }
        let state = activityState(from: game)
        let content = ActivityContent(state: state, staleDate: Calendar.current.date(byAdding: .hour, value: 2, to: Date()))
        // The walk card stays all day, goal reached or not (Alvin: it vanished once the goal was met, Dynamic
        // Island too), and goes at bedtime with your cat. iOS still ends any Live Activity after 8 hours; the next
        // time the app runs in the foreground it starts again.
        let hour = Calendar.current.component(.hour, from: Date())
        let bedtime = hour >= 23 || hour < 5
        let live = Activity<WalkActivityAttributes>.activities.filter { $0.activityState == .active || $0.activityState == .stale }

        if bedtime {
            endAll()
        } else if let current = live.first {
            Task { await current.update(content) }
        } else if game.today.total > 0 {
            do {
                _ = try Activity.request(attributes: WalkActivityAttributes(catName: player.catName, coatRaw: player.coatRaw),
                                         content: content, pushType: nil)
            } catch {
                Log.app.notice("Live Activity not started: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    static func endAll() {
        for activity in Activity<WalkActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
