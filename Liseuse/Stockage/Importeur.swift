import Foundation
import PDFKit
import UIKit
import ZIPFoundation

enum ErreurImport: LocalizedError {
    case formatInconnu
    case fichierIllisible
    case epubInvalide
    case protege

    var errorDescription: String? {
        switch self {
        case .formatInconnu:    "format non pris en charge (ePub ou PDF uniquement)."
        case .fichierIllisible: "fichier illisible ou abîmé."
        case .epubInvalide:     "cet ePub est mal formé."
        case .protege:          "ce livre est protégé (DRM ou mot de passe). Liseuse n'ouvre que les livres sans protection."
        }
    }
}

/// Copie un ePub ou un PDF dans Documents/Livres/<id>/ et en lit les infos.
enum Importeur {
    static func importer(_ source: URL, vers racine: URL) throws -> Livre {
        let id = UUID()
        let nomDossier = id.uuidString
        let dossier = racine.appendingPathComponent(nomDossier, isDirectory: true)
        let fm = FileManager.default
        try fm.createDirectory(at: dossier, withIntermediateDirectories: true)

        do {
            switch source.pathExtension.lowercased() {
            case "pdf":  return try importerPDF(source, id: id, nomDossier: nomDossier, dossier: dossier)
            case "epub": return try importerEPUB(source, id: id, nomDossier: nomDossier, dossier: dossier)
            default:     throw ErreurImport.formatInconnu
            }
        } catch {
            try? fm.removeItem(at: dossier)
            throw error
        }
    }

    // MARK: PDF

    private static func importerPDF(_ source: URL, id: UUID, nomDossier: String, dossier: URL) throws -> Livre {
        let cible = dossier.appendingPathComponent("livre.pdf")
        try FileManager.default.copyItem(at: source, to: cible)

        guard let document = PDFDocument(url: cible) else { throw ErreurImport.fichierIllisible }
        // Avant le nombre de pages : un PDF verrouillé peut annoncer 0 page.
        if document.isLocked { throw ErreurImport.protege }
        guard document.pageCount > 0 else { throw ErreurImport.fichierIllisible }

        let attributs = document.documentAttributes ?? [:]
        let titre = (attributs[PDFDocumentAttribute.titleAttribute] as? String)?.nettoye
            ?? source.deletingPathExtension().lastPathComponent
        let auteur = (attributs[PDFDocumentAttribute.authorAttribute] as? String)?.nettoye ?? ""

        var couverture: String?
        if let page = document.page(at: 0) {
            let vignette = page.thumbnail(of: CGSize(width: 400, height: 600), for: .mediaBox)
            if let png = vignette.pngData(),
               (try? png.write(to: dossier.appendingPathComponent("couverture.png"))) != nil {
                couverture = "couverture.png"
            }
        }

        return Livre(id: id, titre: titre, auteur: auteur, type: .pdf, dossier: nomDossier,
                     fichier: "livre.pdf", couverture: couverture, total: document.pageCount)
    }

    // MARK: ePub

    private static func importerEPUB(_ source: URL, id: UUID, nomDossier: String, dossier: URL) throws -> Livre {
        let fm = FileManager.default
        let contenu = dossier.appendingPathComponent("contenu", isDirectory: true)

        // Un ePub peut être une archive (cas courant) ou un dossier (ePub « paquet »).
        var estDossier: ObjCBool = false
        fm.fileExists(atPath: source.path, isDirectory: &estDossier)
        if estDossier.boolValue {
            try fm.copyItem(at: source, to: contenu)
        } else {
            try fm.createDirectory(at: contenu, withIntermediateDirectories: true)
            do {
                try fm.unzipItem(at: source, to: contenu)
            } catch {
                throw ErreurImport.fichierIllisible
            }
        }

        if estProtege(contenu) { throw ErreurImport.protege }

        let infos = try EPUBParser.lire(contenu)
        guard !infos.chapitres.isEmpty else { throw ErreurImport.epubInvalide }

        // Vignette réduite de la couverture (l'original peut peser plusieurs Mo).
        var couverture: String?
        if let url = infos.couverture, let image = UIImage(contentsOfFile: url.path) {
            let largeur: CGFloat = 400
            let taille = CGSize(width: largeur, height: largeur * image.size.height / max(image.size.width, 1))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let vignette = UIGraphicsImageRenderer(size: taille, format: format).image { _ in
                image.draw(in: CGRect(origin: .zero, size: taille))
            }
            if let png = vignette.pngData(),
               (try? png.write(to: dossier.appendingPathComponent("couverture.png"))) != nil {
                couverture = "couverture.png"
            }
        }

        return Livre(id: id,
                     titre: infos.titre ?? source.deletingPathExtension().lastPathComponent,
                     auteur: infos.auteur ?? "",
                     type: .epub,
                     dossier: nomDossier,
                     chapitres: infos.chapitres.compactMap { relatif($0, a: dossier) },
                     couverture: couverture,
                     total: infos.chapitres.count)
    }

    /// Un ePub est protégé s'il a un fichier de droits, ou si encryption.xml
    /// chiffre autre chose que des polices (l'obfuscation des polices est autorisée).
    private static func estProtege(_ contenu: URL) -> Bool {
        let metaInf = contenu.appendingPathComponent("META-INF")
        if FileManager.default.fileExists(atPath: metaInf.appendingPathComponent("rights.xml").path) {
            return true
        }
        guard let xml = try? String(contentsOf: metaInf.appendingPathComponent("encryption.xml"), encoding: .utf8) else {
            return false
        }
        let regex = try! NSRegularExpression(pattern: #"URI\s*=\s*["']([^"']+)["']"#)
        let extensionsPolices: Set<String> = ["ttf", "otf", "woff", "woff2"]
        let plage = NSRange(xml.startIndex..., in: xml)
        for resultat in regex.matches(in: xml, range: plage) {
            guard let r = Range(resultat.range(at: 1), in: xml) else { continue }
            let ext = (String(xml[r]) as NSString).pathExtension.lowercased()
            if !extensionsPolices.contains(ext) { return true }
        }
        return false
    }

    /// Chemin de `url` relatif à `base`, ou nil s'il en sort.
    private static func relatif(_ url: URL, a base: URL) -> String? {
        let chemin = url.standardizedFileURL.path
        var prefixe = base.standardizedFileURL.path
        if !prefixe.hasSuffix("/") { prefixe += "/" }
        guard chemin.hasPrefix(prefixe) else { return nil }
        return String(chemin.dropFirst(prefixe.count))
    }
}

private extension String {
    var nettoye: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
