import SwiftUI
import SalatCore

struct AdhanView: View {
    @Environment(AppModel.self) private var model
    let adhan: PlayingAdhan
    @State private var volume = 0.7

    var body: some View {
        let player = model.player
        VStack(spacing: Theme.n(3)) {
            HStack(spacing: Theme.n(4)) {
                Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.gold)
                Text("Adhan · \(Format.short(adhan.at, zone: model.timetable?.place.timeZone ?? .current, style: model.settings.clock))").foregroundStyle(Theme.muted)
            }
            .font(Theme.ui(11, .semibold))
            Spacer(minLength: 0)
            Text(adhan.name).font(Theme.serif(adhan.name.count > 10 ? 17 : 21)).foregroundStyle(Theme.gold).lineLimit(1).minimumScaleFactor(0.7)
            Text(player.words(at: player.offset))
                .font(Theme.arabic(17)).foregroundStyle(Theme.ink).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6)
                .environment(\.layoutDirection, .rightToLeft)
                .opacity(player.track.hasWords ? 1 : 0)
            Spacer(minLength: 0)
            ProgressLine(fraction: player.length > 0 ? player.position / player.length : 0).padding(.horizontal, Theme.n(14))
            Label2("\(clock(player.position)) of \(clock(player.length)) · tap to stop", 10, Theme.muted, center: true)
            Pill(label: "Stop", kind: .red, icon: "stop.fill", height: 36) { model.stopAdhan() }
        }
        .padding(.horizontal, Theme.n(10))
        .padding(.bottom, Theme.n(6))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.navy.ignoresSafeArea())
        // Any tap stops the adhan.
        .contentShape(Rectangle())
        .onTapGesture { model.stopAdhan() }
        .focusable()
        .digitalCrownRotation($volume, from: 0, through: 1, by: 0.05, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
        .onChange(of: volume) { _, v in model.setVolume(v) }
        .onAppear { volume = model.settings.adhanVolume }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func clock(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
}
