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
                              outfitsRaw: player.outfitsWorn.map(\.rawValue))
    }

    static func activityState(from game: GameStore) -> WalkActivityAttributes.ContentState {
        let next = game.nextFind
        return WalkActivityAttributes.ContentState(steps: game.today.total, goal: game.goal.target,
                                                   nextFindSteps: next?.steps, nextFindName: next?.reward?.displayName,
                                                   isRunning: game.isRunningNow, updatedAt: Date())
    }

    static func update(from game: GameStore) {
        guard let player = game.player, let snapshot = snapshot(from: game) else { return }
        if SnapshotStore.load() != snapshot {
            SnapshotStore.save(snapshot)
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
        let reachedGoal = game.goalReached

        if let current = Activity<WalkActivityAttributes>.activities.first {
            Task {
                if reachedGoal {
                    await current.end(content, dismissalPolicy: .after(Date().addingTimeInterval(30 * 60)))
                } else {
                    await current.update(content)
                }
            }
        } else if !reachedGoal && game.today.total > 0 {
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
