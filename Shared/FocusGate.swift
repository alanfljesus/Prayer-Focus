import Foundation
import DeviceActivity
import FamilyControls
import ManagedSettings

/// Shared by the app and its Device Activity extension. App names and screen
/// contents are never stored. The system picker returns opaque tokens.
enum FocusGate {
    static let activity = DeviceActivityName("dailyPrayer")
    static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("prayer"))
    static let defaults: UserDefaults? = {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "PrayerGroupID") as? String,
              FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil
        else { return nil }
        return UserDefaults(suiteName: group)
    }()

    static var day: PrayerDay {
        PrayerDay(history: (defaults ?? .standard).stringArray(forKey: "days") ?? [])
    }

    static var selection: FamilyActivitySelection {
        guard let data = defaults?.data(forKey: "selection"),
              let value = try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return FamilyActivitySelection() }
        return value
    }

    static func count(_ choice: FamilyActivitySelection) -> Int {
        choice.applicationTokens.count + choice.categoryTokens.count + choice.webDomainTokens.count
    }

    static func schedule() throws {
        try DeviceActivityCenter().startMonitoring(activity, during: DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0, second: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
            repeats: true
        ))
    }

    static func stop() {
        defaults?.removeObject(forKey: "selection")
        DeviceActivityCenter().stopMonitoring([activity])
        store.clearAllSettings()
    }

    static func finishPrayer() {
        let prefs = defaults ?? UserDefaults.standard
        prefs.set(day.afterPrayer, forKey: "days")
        store.clearAllSettings()
    }

    static func reconcile() {
        guard defaults != nil else { return }
        let chosen = selection
        guard day.needsShield(hasSelection: count(chosen) > 0) else {
            store.clearAllSettings()
            return
        }
        let apps = chosen.applicationTokens
        let categories = chosen.categoryTokens
        let domains = chosen.webDomainTokens
        store.shield.applications = apps.isEmpty ? nil : apps
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        store.shield.webDomains = domains.isEmpty ? nil : domains
        store.shield.webDomainCategories = categories.isEmpty ? nil : .specific(categories)
        // If prayer completed while this extension was starting, the unlock wins.
        if day.prayed { store.clearAllSettings() }
    }
}
