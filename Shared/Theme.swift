import SwiftUI
import WatchKit
import CoreText

enum Theme {
    static func hex(_ v: UInt32) -> Color { Color(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255) }
    static let navy = hex(0x10172E), card = hex(0x1C2547), card2 = hex(0x27325C)
    static let ink = hex(0xF3F1EA), muted = hex(0xB7BED2), dim = hex(0x8891B0)
    static let gold = hex(0xE8B83A), goldSoft = hex(0x33301F), onGold = hex(0x1A1400)
    static let green = hex(0x9BD3AA), greenSoft = hex(0x17362A), red = hex(0xFF8C7C), redSoft = hex(0x3A1F2A), stop = hex(0xC8382C)

    /// The designs are drawn 176 points wide.
    static let k: CGFloat = min(1.2, max(0.9, WKInterfaceDevice.current().screenBounds.width / 176))
    static func n(_ v: CGFloat) -> CGFloat { (v * k).rounded(.toNearestOrAwayFromZero) }

    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size * k, weight: weight) }
    /// Fraunces for prayer names, headings and the countdown.
    static func serif(_ size: CGFloat) -> Font { FontLoader.fraunces(size * k) }
    static func arabic(_ size: CGFloat) -> Font { .custom("AmiriQuran-Regular", fixedSize: size * k) }
}

enum FontLoader {
    static func register() {
        for name in ["Fraunces", "AmiriQuran-Regular"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
        }
    }

    /// The bundled Fraunces is variable and opens at its heaviest weight, so ask for semibold.
    static func fraunces(_ size: CGFloat) -> Font {
        let weight = 0x7767_6874, optical = 0x6F70_737A   // 'wght', 'opsz'
        let attributes: [CFString: Any] = [kCTFontNameAttribute: "Fraunces-Regular",
                                           kCTFontVariationAttribute: [weight: 600, optical: Double(min(144, max(9, size)))]]
        let descriptor = CTFontDescriptorCreateWithAttributes(attributes as CFDictionary)
        return Font(CTFontCreateWithFontDescriptor(descriptor, size, nil))
    }
}
