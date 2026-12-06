import SwiftUI
import WatchKit
import UserNotifications

/// The long look: the prayer in gold, what it means under it. The system draws the app's name and the buttons.
struct NotificationLook: View {
    var title = ""
    var words = ""
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.n(3)) {
            Text(title).font(Theme.serif(16)).foregroundStyle(Theme.gold)
            Text(words).font(Theme.ui(12)).foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.n(9))
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.n(13), style: .continuous))
    }
}

final class PrayerNotificationController: WKUserNotificationHostingController<NotificationLook> {
    private var look = NotificationLook()
    override var body: NotificationLook { look }
    override func didReceive(_ notification: UNNotification) {
        look = NotificationLook(title: notification.request.content.title, words: notification.request.content.body)
    }
}
