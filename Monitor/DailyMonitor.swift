import DeviceActivity

final class DailyMonitor: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        guard activity == FocusGate.activity else { return }
        // iOS can deliver this callback after midnight or on first use.
        // Re-read the date to avoid blocking someone who has already prayed.
        FocusGate.reconcile()
    }
}
