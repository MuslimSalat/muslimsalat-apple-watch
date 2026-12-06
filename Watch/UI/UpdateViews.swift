import SwiftUI
import SalatCore

enum UpdateSheet: Int, Identifiable { case available, must; var id: Int { rawValue } }

struct NoticeItem: Identifiable { let notice: AppsInfo.Notice; var id: String { notice.id } }

struct UpdateSheetView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let sheet: UpdateSheet

    var body: some View {
        let state = model.updateState
        let offer = sheet == .must ? state.mustUpdate : state.newer
        ScrollView {
            VStack(spacing: Theme.n(4)) {
                Text(sheet == .must ? "Please update" : "Update available").font(Theme.serif(15.5)).foregroundStyle(sheet == .must ? Theme.gold : Theme.ink)
                if let offer {
                    if sheet == .available { Label2("Version \(offer.version)", 11, Theme.gold, .semibold, center: true) }
                    if !offer.message.isEmpty { Label2(offer.message, 11, Theme.ink, center: true) }
                }
                Label2(sheet == .must ? "Update on your iPhone, or in the App Store here. Times and alerts keep working." : "Update on your iPhone, or in the App Store here.", 10.5, Theme.muted, center: true)
                Pill(label: sheet == .must ? "Continue" : "Not now", kind: sheet == .must ? .gold : .grey, height: 31) {
                    if sheet == .available { model.dismissUpdate() }
                    dismiss()
                }
            }
            .padding(.horizontal, Theme.n(8))
        }
        .containerBackground(Theme.navy, for: .navigation)
    }
}

struct NoticeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let notice: AppsInfo.Notice

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.n(5)) {
                Text("Notice").font(Theme.serif(15)).foregroundStyle(Theme.gold)
                Card {
                    Label2(notice.text, 11.5, Theme.ink)
                    // A web address to read elsewhere: the watch has no browser.
                    if let url = notice.url, !url.isEmpty { Label2(url.replacingOccurrences(of: "https://", with: ""), 10.5, Theme.gold, .semibold) }
                }
                Pill(label: "OK", height: 31) { model.sawNotice(notice.id); dismiss() }
            }
            .padding(.horizontal, Theme.n(8))
        }
        .containerBackground(Theme.navy, for: .navigation)
    }
}
