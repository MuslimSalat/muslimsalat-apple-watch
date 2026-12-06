import SwiftUI
import WatchKit
import UserNotifications
import SalatCore

@main
struct MuslimSalatApp: App {
    @WKApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var model = AppModel.shared
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(Theme.gold)
                .task { await model.start() }
                .onChange(of: phase) { _, new in
                    if new == .active { Task { await model.becameActive() } }
                    if new == .background { model.scheduleBackgroundRefresh() }
                }
        }
        .backgroundTask(.appRefresh(AppModel.refreshTaskID)) {
            await AppModel.shared.backgroundRefresh()
        }
        WKNotificationScene(controller: PrayerNotificationController.self, category: PlannedAlert.Category.adhan.rawValue)
        WKNotificationScene(controller: PrayerNotificationController.self, category: PlannedAlert.Category.alert.rawValue)
        WKNotificationScene(controller: PrayerNotificationController.self, category: PlannedAlert.Category.reminder.rawValue)
        WKNotificationScene(controller: PrayerNotificationController.self, category: PlannedAlert.Category.runOut.rawValue)
    }
}

final class AppDelegate: NSObject, WKApplicationDelegate {
    func applicationDidFinishLaunching() {
        FontLoader.register()
        NotificationService.shared.activate()
        PhoneLink.shared.activate()
    }
}
