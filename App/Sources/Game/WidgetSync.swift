import Foundation
import WidgetKit
import ActivityKit
import MeowtownCore

/// Keeps the widgets and the walk Live Activity in step with the game.
@MainActor
enum WidgetSync {
    static func update(from game: GameStore) {
        guard let player = game.player else { return }
        let next = game.nextFind
        let snapshot = WidgetSnapshot(catName: player.catName, coatRaw: player.coatRaw, roomRaw: game.mochiRoom.rawValue,
                                      isEvening: game.isEvening, steps: game.today.total, goal: game.goal.target,
                                      nextFindSteps: next?.steps, nextFindName: next?.reward?.displayName,
                                      visitorName: nil, updated: Date())
        if SnapshotStore.load() != snapshot {
            SnapshotStore.save(snapshot)
            WidgetCenter.shared.reloadAllTimelines()
        }
        updateActivity(game: game, player: player, next: next)
    }

    private static func updateActivity(game: GameStore, player: Player, next: FindThreshold?) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, player.walkActivityEnabled else {
            endAll()
            return
        }
        let state = WalkActivityAttributes.ContentState(steps: game.today.total, goal: game.goal.target,
                                                         nextFindSteps: next?.steps, nextFindName: next?.reward?.displayName,
                                                         isRunning: game.isRunningNow)
        let content = ActivityContent(state: state, staleDate: Calendar.current.date(byAdding: .hour, value: 2, to: Date()))
        let reachedGoal = game.today.total >= game.goal.target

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
