import SwiftUI
import SalatCore

struct Label2: View {
    let text: String
    var size: CGFloat = 13
    var color: Color = Theme.ink
    var weight: Font.Weight = .regular
    var center = false
    init(_ text: String, _ size: CGFloat = 13, _ color: Color = Theme.ink, _ weight: Font.Weight = .regular, center: Bool = false) {
        self.text = text; self.size = size; self.color = color; self.weight = weight; self.center = center
    }
    var body: some View {
        Text(LocalizedStringKey(text)).font(Theme.ui(size, weight)).foregroundStyle(color)
            .multilineTextAlignment(center ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: center ? .infinity : nil)
    }
}

enum PillKind { case gold, grey, red, plain
    var back: Color { switch self { case .gold: Theme.gold; case .grey: Theme.card2; case .red: Theme.stop; case .plain: .clear } }
    var front: Color { switch self { case .gold: Theme.onGold; case .grey: Theme.ink; case .red: .white; case .plain: Theme.gold } }
}

struct Pill: View {
    let label: String
    var kind: PillKind = .gold
    var icon: String?
    var height: CGFloat = 33
    let action: () -> Void
    var body: some View {
        Button(action: action) { PillLabel(label: label, kind: kind, icon: icon, height: height) }.buttonStyle(.plain)
    }
}

struct PillLabel: View {
    let label: String
    var kind: PillKind = .gold
    var icon: String?
    var height: CGFloat = 33
    var body: some View {
        HStack(spacing: Theme.n(5)) {
            if let icon { Image(systemName: icon).font(Theme.ui(12, .semibold)) }
            Text(LocalizedStringKey(label)).font(Theme.ui(13.5, .semibold)).lineLimit(1).minimumScaleFactor(0.75)
        }
        .foregroundStyle(kind.front)
        .frame(maxWidth: .infinity, minHeight: Theme.n(height))
        .padding(.horizontal, Theme.n(8))
        .background(kind.back, in: Capsule())
        .contentShape(Capsule())
    }
}

struct Card<Content: View>: View {
    var back: Color = Theme.card
    var padding: CGFloat = 8
    var spacing: CGFloat = 2
    var alignment: HorizontalAlignment = .leading
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: alignment, spacing: Theme.n(spacing)) { content }
            .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
            .padding(.vertical, Theme.n(padding)).padding(.horizontal, Theme.n(10))
            .background(back, in: RoundedRectangle(cornerRadius: Theme.n(13), style: .continuous))
    }
}

enum Trail { case chevron, none }

/// A settings row; use it as the label of a button or link.
struct ItemRow: View {
    let name: String
    var value: String = ""
    var sub: String = ""
    var icon: String?
    var trail: Trail = .chevron
    var selected = false
    var body: some View {
        HStack(spacing: Theme.n(7)) {
            if let icon { Image(systemName: icon).font(Theme.ui(12, .semibold)).foregroundStyle(Theme.gold).frame(width: Theme.n(16)) }
            VStack(alignment: .leading, spacing: 0) {
                Label2(name, 13.5, Theme.ink, selected ? .semibold : .medium)
                if !sub.isEmpty { Label2(sub, 11, Theme.muted) }
            }
            Spacer(minLength: 0)
            if !value.isEmpty { Text(value).font(Theme.ui(12)).foregroundStyle(selected ? Theme.gold : Theme.muted).lineLimit(1) }
            if selected { Image(systemName: "checkmark").font(Theme.ui(12, .bold)).foregroundStyle(Theme.gold) }
            else if trail == .chevron { Image(systemName: "chevron.right").font(Theme.ui(9, .semibold)).foregroundStyle(Theme.dim) }
        }
        .frame(minHeight: Theme.n(22))
        .padding(.vertical, Theme.n(7)).padding(.horizontal, Theme.n(10))
        .background(selected ? Theme.goldSoft : Theme.card, in: RoundedRectangle(cornerRadius: Theme.n(13), style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct Item: View {
    let name: String
    var value: String = ""
    var sub: String = ""
    var icon: String?
    var trail: Trail = .chevron
    var selected = false
    let action: () -> Void
    var body: some View {
        Button(action: action) { ItemRow(name: name, value: value, sub: sub, icon: icon, trail: trail, selected: selected) }.buttonStyle(.plain)
    }
}

struct SwitchRow: View {
    let name: String
    var sub: String = ""
    @Binding var on: Bool
    var body: some View {
        Toggle(isOn: $on) {
            VStack(alignment: .leading, spacing: 0) {
                Label2(name, 13, Theme.ink, .medium)
                if !sub.isEmpty { Label2(sub, 10.5, Theme.muted) }
            }
        }
        .tint(Theme.hex(0xB8860B))
        .padding(.vertical, Theme.n(6)).padding(.horizontal, Theme.n(10))
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.n(13), style: .continuous))
    }
}

struct ProgressLine: View {
    let fraction: Double
    var color: Color = Theme.gold
    var track: Color = Theme.card2
    var height: CGFloat = 4
    var body: some View {
        GeometryReader { g in
            Capsule().fill(track).overlay(alignment: .leading) { Capsule().fill(color).frame(width: max(0, g.size.width * min(1, fraction))) }.clipShape(Capsule())
        }
        .frame(height: Theme.n(height))
        .accessibilityHidden(true)
    }
}

struct Chip: View {
    let text: String
    var icon: String
    var color: Color = Theme.gold
    var back: Color = Theme.goldSoft
    var body: some View {
        HStack(spacing: Theme.n(4)) {
            Image(systemName: icon).font(Theme.ui(9, .bold))
            Text(LocalizedStringKey(text)).font(Theme.ui(11, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .foregroundStyle(color)
        .padding(.vertical, Theme.n(3)).padding(.horizontal, Theme.n(8))
        .background(back, in: Capsule())
    }
}

/// "Times: <mosque>": always says whose times these are.
struct Whose: View {
    let mosque: String
    var color: Color = Theme.muted
    var size: CGFloat = 10
    var lines: Int? = 2
    var center = true
    var body: some View {
        if !mosque.isEmpty {
            Text("Times: \(mosque)").font(Theme.ui(size, .medium)).foregroundStyle(color)
                .multilineTextAlignment(center ? .center : .leading).lineLimit(lines)
                .fixedSize(horizontal: false, vertical: lines == nil)
                .frame(maxWidth: .infinity, alignment: center ? .center : .leading)
        }
    }
}

/// A whole-screen message: icon, heading, words, then buttons at the foot.
struct Message<Buttons: View>: View {
    var icon: String
    var color: Color = Theme.gold
    let title: String
    let words: String
    @ViewBuilder let buttons: Buttons
    var body: some View {
        ScrollView {
            VStack(spacing: Theme.n(6)) {
                Image(systemName: icon).font(Theme.ui(24)).foregroundStyle(color)
                Text(LocalizedStringKey(title)).font(Theme.serif(15.5)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                Label2(words, 11.5, Theme.muted, center: true)
                VStack(spacing: Theme.n(4)) { buttons }.padding(.top, Theme.n(4))
            }
            .padding(.horizontal, Theme.n(8))
        }
    }
}

struct Spinner: View {
    var text: String
    var sub: String = ""
    var body: some View {
        VStack(spacing: Theme.n(7)) {
            ProgressView().tint(Theme.gold)
            Label2(text, 13, Theme.ink, .semibold, center: true)
            if !sub.isEmpty { Label2(sub, 11, Theme.muted, center: true) }
        }
    }
}

extension View {
    /// The navy ground of every screen.
    func navyPage() -> some View { containerBackground(Theme.navy, for: .navigation) }

    /// A scrolling settings page with its gold title.
    func page(_ title: String) -> some View {
        ScrollView { VStack(spacing: Theme.n(4)) { self }.padding(.horizontal, Theme.n(4)) }
            .navigationTitle(LocalizedStringKey(title))
            .navyPage()
    }
}

extension AlertMode {
    var icon: String {
        switch self {
        case .adhan: "speaker.wave.2.fill"
        case .chime: "bell"
        case .vibrate: "applewatch.radiowaves.left.and.right"
        case .silent: "bell.slash"
        case .off: "nosign"
        }
    }
    var title: String {
        switch self {
        case .adhan: String(localized: "Adhan")
        case .chime: String(localized: "Chime")
        case .vibrate: String(localized: "Vibrate")
        case .silent: String(localized: "Silent")
        case .off: String(localized: "Off")
        }
    }
}
