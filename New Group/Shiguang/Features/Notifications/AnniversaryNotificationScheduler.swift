import Foundation
import EventKit

@MainActor
struct AnniversaryCalendarScheduler {
  private static let savedEventIdentifiersKey = "anniversaryReminders.calendarEventIdentifiers"

  private let eventStore: EKEventStore
  private let calendar: Calendar
  private let defaults: UserDefaults

  init(
    eventStore: EKEventStore = EKEventStore(),
    calendar: Calendar = .shiguang,
    defaults: UserDefaults = .standard
  ) {
    self.eventStore = eventStore
    self.calendar = calendar
    self.defaults = defaults
  }

  func enableAndSync(records: [GrowthRecord], now: Date = Date()) async throws {
    let granted = try await eventStore.requestFullAccessToEvents()
    guard granted else { throw AnniversaryReminderError.calendarAccessDenied }
    try await sync(records: records, now: now)
  }

  func sync(records: [GrowthRecord], now: Date = Date()) async throws {
    guard hasCalendarAccess else {
      throw AnniversaryReminderError.calendarAccessDenied
    }
    guard let targetCalendar = eventStore.defaultCalendarForNewEvents else {
      throw AnniversaryReminderError.calendarUnavailable
    }

    try removeSavedEvents(commit: false)
    let entries = AnniversarySchedule.upcomingCalendarEntries(
      records: records,
      now: now,
      calendar: calendar
    )
    let events = entries.map { entry in
      let event = EKEvent(eventStore: eventStore)
      event.calendar = targetCalendar
      event.title = "成长周年：\(entry.title)"
      event.startDate = entry.startDate
      event.endDate = calendar.date(byAdding: .hour, value: 1, to: entry.startDate)
        ?? entry.startDate.addingTimeInterval(60 * 60)
      event.notes = "由拾光星球根据成长记录创建"
      event.addAlarm(EKAlarm(relativeOffset: 0))
      return event
    }
    for event in events {
      try eventStore.save(event, span: .thisEvent, commit: false)
    }
    try eventStore.commit()
    let identifiers = events.compactMap(\.eventIdentifier)
    defaults.set(identifiers, forKey: Self.savedEventIdentifiersKey)
  }

  func disable() async throws {
    guard hasCalendarAccess else {
      defaults.removeObject(forKey: Self.savedEventIdentifiersKey)
      return
    }
    try removeSavedEvents(commit: true)
    defaults.removeObject(forKey: Self.savedEventIdentifiersKey)
  }

  private var hasCalendarAccess: Bool {
    switch EKEventStore.authorizationStatus(for: .event) {
    case .authorized, .fullAccess:
      true
    case .notDetermined, .restricted, .denied, .writeOnly:
      false
    @unknown default:
      false
    }
  }

  private func removeSavedEvents(commit: Bool) throws {
    let identifiers = defaults.stringArray(forKey: Self.savedEventIdentifiersKey) ?? []
    for identifier in identifiers {
      guard let event = eventStore.event(withIdentifier: identifier) else { continue }
      try eventStore.remove(event, span: .thisEvent, commit: false)
    }
    if commit, !identifiers.isEmpty {
      try eventStore.commit()
    }
  }
}

enum AnniversaryReminderError: Error, Equatable {
  case calendarAccessDenied
  case calendarUnavailable
}
