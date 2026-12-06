import Foundation
import UserNotifications
import WatchKit
import SalatCore

final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()
    static let play = "PLAY", stop = "STOP", open = "OPEN", testID = "ms.test"

    private var center: UNUserNotificationCenter { .current() }

    func activate() {
        center.delegate = self
        let play = UNNotificationAction(identifier: Self.play, title: String(localized: "Play adhan"), options: [.foreground], icon: .init(systemImageName: "play.fill"))
        let stop = UNNotificationAction(identifier: Self.stop, title: String(localized: "Stop"), options: [], icon: .init(systemImageName: "stop.fill"))
        let open = UNNotificationAction(identifier: Self.open, title: String(localized: "Open"), options: [.foreground])
        func category(_ c: PlannedAlert.Category, _ actions: [UNNotificationAction]) -> UNNotificationCategory {
            UNNotificationCategory(identifier: c.rawValue, actions: actions, intentIdentifiers: [])
        }
        center.setNotificationCategories([category(.adhan, [play, stop]), category(.alert, [stop]), category(.reminder, []), category(.runOut, [open])])
    }

    func isDenied() async -> Bool { await center.notificationSettings().authorizationStatus == .denied }

    func request() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false }

    private func content(_ a: PlannedAlert, breakThroughFocus: Bool) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.title = a.title
        c.body = a.body
        c.categoryIdentifier = a.category.rawValue
        c.sound = a.sound ? .default : nil
        let prayer = a.category == .adhan || a.category == .alert
        c.interruptionLevel = breakThroughFocus && prayer ? .timeSensitive : .active
        var info: [String: Any] = ["mode": a.mode.rawValue, "at": a.date.timeIntervalSince1970]
        if let m = a.moment { info["moment"] = m.rawValue }
        c.userInfo = info
        return c
    }

    /// Adds the new plan first (a request with the same identifier replaces the old one), then removes what is no longer wanted,
    /// so there is never a moment with nothing set.
    func replace(with plan: AlertPlan, breakThroughFocus: Bool) async {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let wanted = Set(plan.alerts.map(\.id))
        let stale = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("ms.") && $0 != Self.testID && !wanted.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        for a in plan.alerts {
            var when = utc.dateComponents([.year, .month, .day, .hour, .minute, .second], from: a.date)
            when.timeZone = utc.timeZone
            let request = UNNotificationRequest(identifier: a.id, content: content(a, breakThroughFocus: breakThroughFocus),
                                                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))
            try? await center.add(request)
        }
    }

    func test(mode: AlertMode, breakThroughFocus: Bool) async {
        let a = PlannedAlert(id: Self.testID, date: Date().addingTimeInterval(5), title: String(localized: "Test alert"),
                             body: String(localized: "This is how a prayer alert reaches you."), category: mode == .adhan ? .adhan : .alert, mode: mode == .off ? .vibrate : mode, moment: .fajr)
        try? await center.add(UNNotificationRequest(identifier: a.id, content: content(a, breakThroughFocus: breakThroughFocus),
                                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }

    // MARK: - Delegate

    private static func read(_ content: UNNotificationContent) -> (Moment, AlertMode, Date) {
        let moment = (content.userInfo["moment"] as? String).flatMap(Moment.init) ?? .fajr
        let mode = (content.userInfo["mode"] as? String).flatMap(AlertMode.init) ?? .vibrate
        let at = (content.userInfo["at"] as? Double).map { Date(timeIntervalSince1970: $0) } ?? Date()
        return (moment, mode, at)
    }

    /// The app is on screen at prayer time: the adhan or chime plays by itself.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        let (moment, mode, at) = Self.read(notification.request.content)
        let category = PlannedAlert.Category(rawValue: notification.request.content.categoryIdentifier)
        if category == .adhan {
            await MainActor.run {
                WKInterfaceDevice.current().play(.notification)
                AppModel.shared.playAdhan(moment, at: at)
            }
            return [.list]
        }
        if mode == .chime {
            await MainActor.run {
                WKInterfaceDevice.current().play(.notification)
                AppModel.shared.player.chime()
            }
            return [.banner, .list]
        }
        return mode == .silent ? [.banner, .list] : [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let (moment, _, at) = Self.read(content)
        let adhan = content.categoryIdentifier == PlannedAlert.Category.adhan.rawValue
        let action = response.actionIdentifier
        await MainActor.run {
            if action == Self.play || (adhan && action == UNNotificationDefaultActionIdentifier) {
                AppModel.shared.playAdhan(moment, at: at)
            } else if action == Self.stop {
                AppModel.shared.stopAdhan()
            }
        }
    }
}
