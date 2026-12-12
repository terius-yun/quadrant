import SwiftUI

extension RGB {
    public var color: Color { Color(.sRGB, red: Double(r), green: Double(g), blue: Double(b), opacity: 1) }
}
