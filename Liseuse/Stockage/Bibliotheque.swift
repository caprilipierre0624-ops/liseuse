import Foundation
import SwiftUI

@MainActor
final class Bibliotheque: ObservableObject {
    @Published private(set) var livres: [Livre] = []
    @Published var enCours = false
    @Published var erreur: String?

    static let racine: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Livres", isDirectory: true)

    private var fichierIndex: URL {
        Self.racine.appendingPathComponent("bibliotheque.json")
    }

    init() {
        try? FileManager.default.createDirectory(at: Self.racine, withIntermediateDirectories: true)
        charger()
    }

    /// Livres triés : les derniers lus d'abord, puis les derniers ajoutés.
    var livresTries: [Livre] {
        livres.sorted { ($0.dateLecture ?? $0.dateAjout) > ($1.dateLecture ?? $1.dateAjout) }
    }

    func livre(_ id: UUID) -> Livre? {
        livres.first { $0.id == id }
    }

    func dossier(de livre: Livre) -> URL {
        Self.racine.appendingPathComponent(livre.dossier, isDirectory: true)
    }

    func couverture(de livre: Livre) -> URL? {
        livre.couverture.map { dossier(de: livre).appendingPathComponent($0) }
    }

    // MARK: Import

    func importer(_ urls: [URL]) {
        enCours = true
        let racine = Self.racine
        Task {
            var echecs: [String] = []
            for url in urls {
                do {
                    let livre = try await Task.detached(priority: .userInitiated) {
                        let acces = url.startAccessingSecurityScopedResource()
                        defer { if acces { url.stopAccessingSecurityScopedResource() } }
                        return try Importeur.importer(url, vers: racine)
                    }.value
                    livres.append(livre)
                    sauver()
                } catch {
                    echecs.append("« \(url.lastPathComponent) » : \(error.localizedDescription)")
                }
            }
            enCours = false
            if !echecs.isEmpty {
                erreur = echecs.joined(separator: "\n")
            }
        }
    }

    // MARK: Modifications

    func mettreAJour(_ livre: Livre) {
        guard let i = livres.firstIndex(where: { $0.id == livre.id }) else { return }
        livres[i] = livre
        sauver()
    }

    func supprimer(_ livre: Livre) {
        try? FileManager.default.removeItem(at: dossier(de: livre))
        livres.removeAll { $0.id == livre.id }
        sauver()
    }

    // MARK: Persistance

    private func charger() {
        guard let data = try? Data(contentsOf: fichierIndex) else { return }
        livres = (try? JSONDecoder().decode([Livre].self, from: data)) ?? []
    }

    private func sauver() {
        do {
            let data = try JSONEncoder().encode(livres)
            try data.write(to: fichierIndex, options: .atomic)
        } catch {
            erreur = "Impossible d'enregistrer la bibliothèque : \(error.localizedDescription)"
        }
    }
}
