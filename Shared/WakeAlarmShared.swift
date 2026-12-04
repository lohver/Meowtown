import Foundation
#if canImport(AlarmKit)
import AlarmKit

/// Travels with the wake-up alarm so the snooze screen can show the right cat.
struct WakeUpMetadata: AlarmMetadata {
    var catName: String
    var coatRaw: String
}
#endif
