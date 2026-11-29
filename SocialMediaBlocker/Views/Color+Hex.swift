// AppBlocker — Color+Hex.swift
// SwiftUI Color initializer from a CSS-style hex string.

import SwiftUI

extension Color {

    /// Creates a `Color` from a CSS hex string such as `"#FF2D55"` or `"FF2D55"`.
    ///
    /// Falls back to `.gray` if the string cannot be parsed.
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
                         .replacingOccurrences(of: "#", with: "")

        guard cleaned.count == 6, let rgb = UInt64(cleaned, radix: 16) else {
            self = .gray
            return
        }

        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >>  8) & 0xFF) / 255
        let b = Double( rgb        & 0xFF) / 255

        self.init(red: r, green: g, blue: b)
    }
}

