import SwiftUI
import SalatCore

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Group {
            if model.settings.setUp {
                NavigationStack(path: $model.path) {
                    TodayView()
                        .navigationDestination(for: Route.self) { destination($0) }
                }
            } else {
                FirstRunView()
            }
        }
        .fullScreenCover(item: $model.playing) { AdhanView(adhan: $0).environment(model) }
        .sheet(item: Binding(get: { model.settings.setUp ? model.updateState.notice.map(NoticeItem.init) : nil }, set: { if $0 == nil, let n = model.updateState.notice { model.sawNotice(n.id) } })) {
            NoticeView(notice: $0.notice).environment(model)
        }
    }

    @ViewBuilder private func destination(_ r: Route) -> some View {
        switch r {
        case .qibla: QiblaView()
        case .settings: SettingsView()
        case .location: LocationView()
        case .search: SearchView()
        case .method: MethodView()
        case .asr: AsrView()
        case .alerts: AlertsView()
        case .alertMode(let m): AlertModeView(moment: m)
        case .reminder: ReminderView()
        case .ramadan: RamadanView()
        case .display: DisplayView()
        case .iphone: PhoneView()
        case .about: AboutView()
        }
    }
}
