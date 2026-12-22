import SwiftUI
import DeviceActivity
import FamilyControls
import ManagedSettings
import UIKit

@main
struct PrayerFocusApp: App {
    var body: some Scene {
        WindowGroup { PrayerHome().preferredColorScheme(.dark) }
    }
}

@MainActor
final class PrayerModel: ObservableObject {
    @Published var day = FocusGate.day
    @Published var selection = FocusGate.selection
    @Published var pending = FamilyActivitySelection()
    @Published var picking = false
    @Published var authorizing = false
    @Published var enabled = false
    @Published var problem: String?
    @Published var flow: Flow?
    enum Flow: String, Identifiable {
        case praying, complete
        var id: String { rawValue }
    }

    var count: Int { FocusGate.count(selection) }
    var allowed: Bool { AuthorizationCenter.shared.authorizationStatus == .approved }

    func refresh() {
        let previous = day.today
        day = FocusGate.day
        if previous != day.today && flow == .complete { flow = nil }
        selection = FocusGate.selection
        enabled = false
        guard FocusGate.defaults != nil else { return }
        guard allowed else {
            if AuthorizationCenter.shared.authorizationStatus == .denied && count > 0 {
                FocusGate.stop()
                selection = FamilyActivitySelection()
            }
            return
        }
        guard count > 0 else {
            FocusGate.store.clearAllSettings()
            return
        }
        do {
            if !DeviceActivityCenter().activities.contains(FocusGate.activity) {
                try FocusGate.schedule()
            }
            enabled = true
            FocusGate.reconcile()
        } catch {
            FocusGate.store.clearAllSettings()
            problem = "Daily blocking could not start. Choose apps again to retry."
        }
    }

    func chooseApps() async {
        guard !authorizing else { return }
        guard FocusGate.defaults != nil else {
            problem = "Screen Time needs a build signed with the Prayer Focus App Group. You can still pray on this device."
            return
        }
        authorizing = true
        defer { authorizing = false }
        do {
            if !allowed {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            }
            guard allowed else { throw PermissionError.missing }
            pending = FocusGate.selection
            picking = true
        } catch {
            problem = "Screen Time access is off. Allow Prayer Focus under Settings → Screen Time, then try again."
        }
    }

    private enum PermissionError: Error { case missing }

    func saveSelection() {
        picking = false
        guard allowed, let prefs = FocusGate.defaults else {
            problem = "Screen Time access is unavailable. Please choose apps again."
            return
        }
        guard pending.applicationTokens.count <= 50, pending.webDomainTokens.count <= 50 else {
            problem = "Choose up to 50 apps and 50 websites, or select a category instead."
            return
        }
        if FocusGate.count(pending) == 0 {
            FocusGate.stop()
            refresh()
            return
        }
        do {
            let data = try PropertyListEncoder().encode(pending)
            try FocusGate.schedule()
            prefs.set(data, forKey: "selection")
            selection = pending
            enabled = true
            day = FocusGate.day
            FocusGate.reconcile()
        } catch {
            problem = "Could not set up daily blocking. Your previous choices were kept."
        }
    }

    func complete() {
        guard flow == .praying else { return }
        FocusGate.finishPrayer()
        day = FocusGate.day
        flow = .complete
    }
}
