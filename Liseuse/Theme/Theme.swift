import SwiftUI

/// Palette Pierroshownfire : sépia, cuir, laiton, crème, rouge vin.
enum Palette {
    static let sepia  = Color(hex: 0x1C120B)
    static let cuir   = Color(hex: 0x5A3220)
    static let laiton = Color(hex: 0xC9A04A)
    static let creme  = Color(hex: 0xECE2C8)
    static let vin    = Color(hex: 0x8E1A2A)
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    /// Playfair Display 900 (repli : police système si le fichier n'est pas ajouté).
    static func titre(_ taille: CGFloat) -> Font {
        .custom("PlayfairDisplay-Black", size: taille)
    }
    /// EB Garamond (repli : police système).
    static func texte(_ taille: CGFloat) -> Font {
        .custom("EBGaramond-Regular", size: taille)
    }
}

/// Thèmes de lecture pour les ePub.
enum ThemeLecture: String, CaseIterable, Identifiable {
    case creme, sepia, nuit

    var id: String { rawValue }

    var nom: String {
        switch self {
        case .creme: "Crème"
        case .sepia: "Sépia"
        case .nuit:  "Nuit"
        }
    }

    var fond: String {
        switch self {
        case .creme: "#ECE2C8"
        case .sepia: "#5A3220"
        case .nuit:  "#1C120B"
        }
    }

    var encre: String {
        switch self {
        case .creme: "#1C120B"
        case .sepia: "#ECE2C8"
        case .nuit:  "#D8CCB0"
        }
    }

    var lien: String {
        switch self {
        case .creme: "#8E1A2A"
        case .sepia, .nuit: "#C9A04A"
        }
    }

    var couleurFond: Color {
        switch self {
        case .creme: Palette.creme
        case .sepia: Palette.cuir
        case .nuit:  Palette.sepia
        }
    }

    var couleurEncre: Color {
        switch self {
        case .creme: Palette.sepia
        case .sepia: Palette.creme
        case .nuit:  Color(hex: 0xD8CCB0)
        }
    }
}

/// Filet en laiton, pour séparer les blocs.
struct FiletLaiton: View {
    var body: some View {
        Rectangle()
            .fill(Palette.laiton)
            .frame(height: 1)
            .opacity(0.7)
    }
}
