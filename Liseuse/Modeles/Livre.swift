import Foundation

enum TypeLivre: String, Codable {
    case epub, pdf
}

struct MarquePage: Codable, Identifiable, Hashable {
    var id = UUID()
    /// Index de page (PDF) ou de chapitre (ePub).
    var position: Int
    /// Avancée dans le chapitre, de 0 à 1 (ePub seulement).
    var fraction: Double
    var libelle: String
    var date = Date()
}

struct Livre: Codable, Identifiable, Hashable {
    var id: UUID
    var titre: String
    var auteur: String
    var type: TypeLivre
    /// Nom du dossier du livre dans Documents/Livres (chemins relatifs :
    /// le chemin absolu du conteneur de l'app change à chaque mise à jour).
    var dossier: String
    /// PDF : nom du fichier dans le dossier du livre.
    var fichier: String = ""
    /// ePub : chapitres dans l'ordre de lecture, relatifs au dossier du livre.
    var chapitres: [String] = []
    /// Image de couverture, relative au dossier du livre.
    var couverture: String?
    /// Nombre de pages (PDF) ou de chapitres (ePub).
    var total: Int
    /// Page (PDF) ou chapitre (ePub) en cours.
    var position: Int = 0
    /// Avancée dans le chapitre en cours (ePub).
    var fraction: Double = 0
    var marquePages: [MarquePage] = []
    var dateAjout = Date()
    var dateLecture: Date?

    var progression: Double {
        guard total > 0 else { return 0 }
        switch type {
        case .pdf:  return Double(position + 1) / Double(total)
        case .epub: return min(1, (Double(position) + fraction) / Double(total))
        }
    }
}
