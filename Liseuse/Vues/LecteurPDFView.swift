import PDFKit
import SwiftUI

struct LecteurPDFView: View {
    @EnvironmentObject private var biblio: Bibliotheque
    @State private var livre: Livre
    @State private var page: Int
    @State private var pageCible: Int?
    @State private var marquesOuvertes = false

    init(livre: Livre) {
        _livre = State(initialValue: livre)
        _page = State(initialValue: livre.position)
    }

    private var pageMarquee: MarquePage? {
        livre.marquePages.first { $0.position == page }
    }

    var body: some View {
        PDFKitVue(url: biblio.dossier(de: livre).appendingPathComponent(livre.fichier),
                  pageDepart: livre.position,
                  page: $page,
                  pageCible: $pageCible)
            .ignoresSafeArea(edges: .bottom)
            .background(Palette.sepia)
            .navigationTitle(livre.titre)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Palette.sepia, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                Text("Page \(page + 1) sur \(livre.total)")
                    .font(.texte(14))
                    .foregroundStyle(Palette.creme)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Palette.sepia.opacity(0.85), in: Capsule())
                    .padding(.bottom, 8)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        basculerMarque()
                    } label: {
                        Label("Marque-page", systemImage: pageMarquee == nil ? "bookmark" : "bookmark.fill")
                    }
                    Button {
                        marquesOuvertes = true
                    } label: {
                        Label("Marque-pages", systemImage: "list.bullet")
                    }
                }
            }
            .sheet(isPresented: $marquesOuvertes) {
                MarquePagesView(livre: $livre,
                                libellePosition: { "Page \($0.position + 1)" },
                                aller: { pageCible = $0.position })
            }
            .onChange(of: page) { _, nouvelle in
                livre.position = nouvelle
                livre.dateLecture = Date()
                biblio.mettreAJour(livre)
            }
            .onChange(of: livre.marquePages) { _, _ in
                biblio.mettreAJour(livre)
            }
            .onAppear {
                livre.dateLecture = Date()
                biblio.mettreAJour(livre)
            }
    }

    private func basculerMarque() {
        if let marque = pageMarquee {
            livre.marquePages.removeAll { $0.id == marque.id }
        } else {
            livre.marquePages.append(MarquePage(position: page, fraction: 0, libelle: "Page \(page + 1)"))
        }
    }
}

struct PDFKitVue: UIViewRepresentable {
    let url: URL
    let pageDepart: Int
    @Binding var page: Int
    @Binding var pageCible: Int?

    func makeCoordinator() -> Coordinateur { Coordinateur(page: $page) }

    func makeUIView(context: Context) -> PDFView {
        let vue = PDFView()
        vue.backgroundColor = UIColor(Palette.sepia)
        vue.displayMode = .singlePage
        vue.displayDirection = .horizontal
        vue.usePageViewController(true)
        vue.document = PDFDocument(url: url)
        vue.autoScales = true
        context.coordinator.observer(vue)
        // go(to:) est ignoré tant que la vue n'est pas à l'écran : on attend un tour.
        let depart = pageDepart
        DispatchQueue.main.async {
            if let doc = vue.document, doc.pageCount > 0,
               let p = doc.page(at: min(depart, doc.pageCount - 1)) {
                vue.go(to: p)
            }
        }
        return vue
    }

    func updateUIView(_ vue: PDFView, context: Context) {
        guard let cible = pageCible else { return }
        if let p = vue.document?.page(at: cible) { vue.go(to: p) }
        DispatchQueue.main.async { pageCible = nil }
    }

    @MainActor
    final class Coordinateur: NSObject {
        private var page: Binding<Int>

        init(page: Binding<Int>) { self.page = page }

        func observer(_ vue: PDFView) {
            NotificationCenter.default.addObserver(self, selector: #selector(pageChangee(_:)),
                                                   name: .PDFViewPageChanged, object: vue)
        }

        @objc private func pageChangee(_ notification: Notification) {
            guard let vue = notification.object as? PDFView, let courante = vue.currentPage,
                  let index = vue.document?.index(for: courante) else { return }
            if page.wrappedValue != index { page.wrappedValue = index }
        }
    }
}
