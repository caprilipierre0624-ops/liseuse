import Foundation

struct InfosEPUB {
    var titre: String?
    var auteur: String?
    var chapitres: [URL]
    var couverture: URL?
}

/// Lit un ePub décompressé : container.xml → fichier OPF → métadonnées,
/// manifeste et ordre de lecture (spine).
enum EPUBParser {
    static func lire(_ racine: URL) throws -> InfosEPUB {
        let container = racine.appendingPathComponent("META-INF/container.xml")
        guard let dataContainer = try? Data(contentsOf: container) else { throw ErreurImport.epubInvalide }

        let lecteurContainer = LecteurContainer()
        analyser(dataContainer, avec: lecteurContainer)
        guard let cheminOPF = lecteurContainer.cheminOPF?.removingPercentEncoding else {
            throw ErreurImport.epubInvalide
        }

        let opf = racine.appendingPathComponent(cheminOPF)
        guard let dataOPF = try? Data(contentsOf: opf) else { throw ErreurImport.epubInvalide }
        let lecteurOPF = LecteurOPF()
        analyser(dataOPF, avec: lecteurOPF)

        let base = opf.deletingLastPathComponent()
        func resoudre(_ href: String) -> URL {
            let sansAncre = href.components(separatedBy: "#")[0]
            let decode = sansAncre.removingPercentEncoding ?? sansAncre
            return base.appendingPathComponent(decode).standardizedFileURL
        }

        let typesTexte: Set<String> = ["application/xhtml+xml", "text/html", "application/x-dtbook+xml"]
        let chapitres = lecteurOPF.spine
            .compactMap { lecteurOPF.manifeste[$0] }
            .filter { typesTexte.contains($0.type) }
            .map { resoudre($0.href) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }

        // Couverture : propriété EPUB 3 « cover-image », sinon <meta name="cover"> (EPUB 2).
        var couverture: URL?
        if let item = lecteurOPF.manifeste.values.first(where: { $0.proprietes.contains("cover-image") }) {
            couverture = resoudre(item.href)
        } else if let idCouv = lecteurOPF.idCouverture, let item = lecteurOPF.manifeste[idCouv],
                  item.type.hasPrefix("image/") {
            couverture = resoudre(item.href)
        }
        if let c = couverture, !FileManager.default.fileExists(atPath: c.path) { couverture = nil }

        return InfosEPUB(titre: lecteurOPF.titre, auteur: lecteurOPF.auteur,
                         chapitres: chapitres, couverture: couverture)
    }

    private static func analyser(_ data: Data, avec delegue: XMLParserDelegate) {
        let parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = true
        parser.delegate = delegue
        parser.parse()
    }
}

// MARK: - container.xml

private final class LecteurContainer: NSObject, XMLParserDelegate {
    var cheminOPF: String?

    func parser(_ parser: XMLParser, didStartElement element: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String] = [:]) {
        if element == "rootfile", cheminOPF == nil {
            cheminOPF = attributes["full-path"]
        }
    }
}

// MARK: - Fichier OPF

private final class LecteurOPF: NSObject, XMLParserDelegate {
    struct Item { var href: String; var type: String; var proprietes: [String] }

    var titre: String?
    var auteur: String?
    var idCouverture: String?
    var manifeste: [String: Item] = [:]
    var spine: [String] = []

    private var champ: String?
    private var texte = ""

    func parser(_ parser: XMLParser, didStartElement element: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String] = [:]) {
        switch element {
        case "title" where titre == nil, "creator" where auteur == nil:
            champ = element
            texte = ""
        case "meta":
            if attributes["name"] == "cover" { idCouverture = attributes["content"] }
        case "item":
            if let id = attributes["id"], let href = attributes["href"] {
                manifeste[id] = Item(href: href,
                                     type: attributes["media-type"] ?? "",
                                     proprietes: (attributes["properties"] ?? "").split(separator: " ").map(String.init))
            }
        case "itemref":
            if let idref = attributes["idref"], attributes["linear"] != "no" {
                spine.append(idref)
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if champ != nil { texte += string }
    }

    func parser(_ parser: XMLParser, didEndElement element: String, namespaceURI: String?,
                qualifiedName: String?) {
        guard element == champ else { return }
        let valeur = texte.trimmingCharacters(in: .whitespacesAndNewlines)
        if !valeur.isEmpty {
            if element == "title" { titre = valeur } else { auteur = valeur }
        }
        champ = nil
    }
}
