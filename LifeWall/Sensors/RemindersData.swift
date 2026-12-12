import Foundation
import EventKit
import CoreLocation

/// Uses the built-in Reminders app: reads your top tasks and creates geofenced checklists.
enum RemindersData {
    static let store = EKEventStore()

    static var allowed: Bool {
        EKEventStore.authorizationStatus(for: .reminder) == .fullAccess
    }

    static func authorize() async {
        _ = try? await store.requestFullAccessToReminders()
    }

    /// Top incomplete reminders: priority first (!!! = high), then due date.
    static func top(_ count: Int = 3) async -> [String] {
        guard allowed else { return [] }
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        return await withCheckedContinuation { cont in
            _ = store.fetchReminders(matching: predicate) { @Sendable items in
                let cal = Calendar.current
                func rank(_ r: EKReminder) -> Int { r.priority == 0 ? 10 : r.priority }
                func due(_ r: EKReminder) -> Date {
                    r.dueDateComponents.flatMap { cal.date(from: $0) } ?? .distantFuture
                }
                let sorted = (items ?? []).sorted {
                    rank($0) != rank($1) ? rank($0) < rank($1) : due($0) < due($1)
                }
                cont.resume(returning: sorted.prefix(count).compactMap { $0.title })
            }
        }
    }

    /// Reminder that fires when you arrive at / leave a pin. The Reminders app watches the geofence.
    static func geo(_ title: String, notes: String, at pin: Pin, leaving: Bool) -> String? {
        guard allowed, let list = store.defaultCalendarForNewReminders() else { return nil }
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.notes = notes
        reminder.calendar = list
        let place = EKStructuredLocation(title: pin.name)
        place.geoLocation = CLLocation(latitude: pin.lat, longitude: pin.lon)
        place.radius = 150
        let alarm = EKAlarm()
        alarm.structuredLocation = place
        alarm.proximity = leaving ? .leave : .enter
        reminder.addAlarm(alarm)
        do {
            try store.save(reminder, commit: true)
            return reminder.calendarItemIdentifier
        } catch {
            return nil
        }
    }

    static func remove(_ ids: [String]) {
        for id in ids {
            if let reminder = store.calendarItem(withIdentifier: id) as? EKReminder {
                try? store.remove(reminder, commit: true)
            }
        }
    }
}
