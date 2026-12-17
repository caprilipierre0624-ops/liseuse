import SwiftUI
import UniformTypeIdentifiers

struct BibliothequeView: View {
    @EnvironmentObject private var biblio: Bibliotheque
    @State private var importOuvert = false
    @State private var aSupprimer: Livre?
    @State private var recherche = ""

    private let colonnes = [GridItem(.adaptive(minimum: 110, maximum: 160), spacing: 18)]

    private var livresAffiches: [Livre] {
        let tous = biblio.livresTries
        guard !recherche.isEmpty else { return tous }
        return tous.filter {
            $0.titre.localizedCaseInsensitiveContains(recherche)
                || $0.auteur.localizedCaseInsensitiveContains(recherche)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.sepia.ignoresSafeArea()

                if biblio.livres.isEmpty {
                    etatVide
                } else {
                    ScrollView {
                        LazyVGrid(columns: colonnes, spacing: 26) {
                            ForEach(livresAffiches) { livre in
                                NavigationLink(value: livre.id) {
                                    CarteLivre(livre: livre, couverture: biblio.couverture(de: livre))
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        aSupprimer = livre
                                    } label: {
                                        Label("Supprimer", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(20)
                    }
                    .searchable(text: $recherche, prompt: "Titre ou auteur")
                }

                if biblio.enCours {
                    ProgressView("Import…")
                        .padding(24)
                        .background(Palette.cuir, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(Palette.creme)
                }
            }
            .navigationTitle("Ma bibliothèque")
            .toolbarBackground(Palette.sepia, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        importOuvert = true
                    } label: {
                        Label("Ajouter un livre", systemImage: "plus")
                    }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let livre = biblio.livre(id) {
                    switch livre.type {
                    case .pdf:  LecteurPDFView(livre: livre)
                    case .epub: LecteurEPUBView(livre: livre)
                    }
                }
            }
            .fileImporter(isPresented: $importOuvert,
                          allowedContentTypes: [.epub, .pdf],
                          allowsMultipleSelection: true) { resultat in
                if case .success(let urls) = resultat {
                    biblio.importer(urls)
                }
            }
            .alert("Supprimer ce livre ?", isPresented: Binding(
                get: { aSupprimer != nil },
                set: { if !$0 { aSupprimer = nil } }
            ), presenting: aSupprimer) { livre in
                Button("Supprimer", role: .destructive) { biblio.supprimer(livre) }
                Button("Annuler", role: .cancel) {}
            } message: { livre in
                Text("« \(livre.titre) » et ses marque-pages seront effacés de Liseuse.")
            }
            .alert("Import impossible", isPresented: Binding(
                get: { biblio.erreur != nil },
                set: { if !$0 { biblio.erreur = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(biblio.erreur ?? "")
            }
        }
    }

    private var etatVide: some View {
        VStack(spacing: 18) {
            Image(systemName: "books.vertical")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(Palette.laiton)
            Text("Aucun livre")
                .font(.titre(30))
                .foregroundStyle(Palette.creme)
            Text("Ajoute des ePub ou des PDF sans DRM depuis l'app Fichiers.\nLivres gratuits : Gallica, Wikisource, Ebooks libres et gratuits, Project Gutenberg.")
                .font(.texte(17))
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.creme.opacity(0.75))
                .padding(.horizontal, 32)
            Button {
                importOuvert = true
            } label: {
                Text("Ajouter un livre")
                    .font(.titre(18))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(Palette.vin, in: Capsule())
                    .overlay(Capsule().stroke(Palette.laiton, lineWidth: 1))
                    .foregroundStyle(Palette.creme)
            }
        }
    }
}

struct CarteLivre: View {
    let livre: Livre
    let couverture: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Color.clear
                .aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    if let couverture, let image = UIImage(contentsOfFile: couverture.path) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        couvertureParDefaut
                    }
                }
                .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.laiton.opacity(0.6), lineWidth: 1))
            .shadow(color: .black.opacity(0.5), radius: 4, y: 3)

            Text(livre.titre)
                .font(.texte(15).weight(.semibold))
                .foregroundStyle(Palette.creme)
                .lineLimit(2)
            if !livre.auteur.isEmpty {
                Text(livre.auteur)
                    .font(.texte(13))
                    .foregroundStyle(Palette.creme.opacity(0.6))
                    .lineLimit(1)
            }
            ProgressView(value: livre.progression)
                .tint(Palette.laiton)
        }
    }

    private var couvertureParDefaut: some View {
        ZStack {
            Palette.cuir
            VStack(spacing: 10) {
                FiletLaiton().padding(.horizontal, 14)
                Text(livre.titre)
                    .font(.titre(15))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.creme)
                    .lineLimit(4)
                    .padding(.horizontal, 10)
                FiletLaiton().padding(.horizontal, 14)
                Text(livre.type == .pdf ? "PDF" : "ePub")
                    .font(.texte(11))
                    .foregroundStyle(Palette.laiton)
            }
        }
    }
}
