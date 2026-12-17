import SwiftUI
import WebKit

struct LecteurEPUBView: View {
    @EnvironmentObject private var biblio: Bibliotheque
    @State private var livre: Livre
    @State private var chapitre: Int
    @State private var fraction: Double
    @State private var saut: Double?
    @State private var reglagesOuverts = false
    @State private var marquesOuvertes = false
    @AppStorage("taillePolice") private var taillePolice = 19.0
    @AppStorage("themeLecture") private var theme = ThemeLecture.creme

    init(livre: Livre) {
        _livre = State(initialValue: livre)
        _chapitre = State(initialValue: min(livre.position, max(livre.chapitres.count - 1, 0)))
        _fraction = State(initialValue: livre.fraction)
    }

    private var dossierLivre: URL { biblio.dossier(de: livre) }

    private var urlChapitre: URL? {
        guard livre.chapitres.indices.contains(chapitre) else { return nil }
        return dossierLivre.appendingPathComponent(livre.chapitres[chapitre])
    }

    var body: some View {
        Group {
            if let url = urlChapitre {
                EPUBWebVue(chapitre: url,
                           acces: dossierLivre,
                           css: css,
                           fraction: $fraction,
                           saut: $saut,
                           lienInterne: ouvrirLien)
            } else {
                ContentUnavailableView("Chapitre introuvable", systemImage: "exclamationmark.triangle")
            }
        }
        .background(theme.couleurFond.ignoresSafeArea())
        .navigationTitle(livre.titre)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.couleurFond, for: .navigationBar)
        .toolbarColorScheme(theme == .creme ? .light : .dark, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { ajouterMarque() } label: { Label("Marque-page", systemImage: "bookmark") }
                Button { marquesOuvertes = true } label: { Label("Marque-pages", systemImage: "list.bullet") }
                Button { reglagesOuverts = true } label: { Label("Affichage", systemImage: "textformat.size") }
            }
        }
        .safeAreaInset(edge: .bottom) { barreChapitres }
        .sheet(isPresented: $reglagesOuverts) {
            reglages.presentationDetents([.height(260)])
        }
        .sheet(isPresented: $marquesOuvertes) {
            MarquePagesView(livre: $livre,
                            libellePosition: { "Chapitre \($0.position + 1) · \(Int($0.fraction * 100)) %" },
                            aller: { aller(a: $0.position, fraction: $0.fraction) })
        }
        .onChange(of: chapitre) { _, _ in enregistrer() }
        .onChange(of: fraction) { _, _ in enregistrer() }
        .onChange(of: livre.marquePages) { _, _ in biblio.mettreAJour(livre) }
        .onAppear { enregistrer() }
    }

    // MARK: Barre du bas

    private var barreChapitres: some View {
        HStack {
            Button {
                aller(a: chapitre - 1, fraction: 0)
            } label: {
                Image(systemName: "chevron.left").padding(10)
            }
            .disabled(chapitre == 0)

            Spacer()
            VStack(spacing: 2) {
                Text("Chapitre \(chapitre + 1) sur \(livre.chapitres.count)")
                    .font(.texte(14))
                Text("\(Int(livre.progression * 100)) % du livre")
                    .font(.texte(12))
                    .opacity(0.7)
            }
            Spacer()

            Button {
                aller(a: chapitre + 1, fraction: 0)
            } label: {
                Image(systemName: "chevron.right").padding(10)
            }
            .disabled(chapitre >= livre.chapitres.count - 1)
        }
        .foregroundStyle(theme.couleurEncre)
        .tint(theme.couleurEncre)
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(theme.couleurFond.opacity(0.95))
        .overlay(alignment: .top) { FiletLaiton() }
    }

    // MARK: Réglages d'affichage

    private var reglages: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Affichage").font(.titre(22))
            HStack {
                Image(systemName: "textformat.size.smaller")
                Slider(value: $taillePolice, in: 14...30, step: 1)
                Image(systemName: "textformat.size.larger")
            }
            Picker("Thème", selection: $theme) {
                ForEach(ThemeLecture.allCases) { Text($0.nom).tag($0) }
            }
            .pickerStyle(.segmented)
            Spacer()
        }
        .padding(24)
        .tint(Palette.laiton)
    }

    // MARK: Actions

    private func aller(a index: Int, fraction cible: Double) {
        guard livre.chapitres.indices.contains(index) else { return }
        saut = cible
        if index != chapitre { fraction = cible }
        chapitre = index
    }

    /// Lien vers un autre fichier du livre (table des matières, renvois) :
    /// on passe par la navigation par chapitre pour garder l'état cohérent.
    private func ouvrirLien(_ url: URL) {
        let cible = url.standardizedFileURL.path
        if let index = livre.chapitres.firstIndex(where: {
            dossierLivre.appendingPathComponent($0).standardizedFileURL.path == cible
        }) {
            aller(a: index, fraction: 0)
        }
    }

    private func ajouterMarque() {
        // Pas de doublon à la même position.
        if livre.marquePages.contains(where: { $0.position == chapitre && abs($0.fraction - fraction) < 0.01 }) {
            return
        }
        livre.marquePages.append(MarquePage(position: chapitre,
                                            fraction: fraction,
                                            libelle: "Chapitre \(chapitre + 1)"))
    }

    private func enregistrer() {
        livre.position = chapitre
        livre.fraction = fraction
        livre.dateLecture = Date()
        biblio.mettreAJour(livre)
    }

    // MARK: Feuille de style injectée dans les chapitres

    private var css: String {
        """
        html, body { background: \(theme.fond) !important; color: \(theme.encre) !important; }
        body {
          font-family: 'EB Garamond', 'Iowan Old Style', Georgia, serif !important;
          font-size: \(Int(taillePolice))px !important;
          line-height: 1.6 !important;
          margin: 0 !important;
          padding: 24px 22px 60px !important;
          -webkit-text-size-adjust: 100%;
          overflow-wrap: break-word;
        }
        p, div, span, li, blockquote, td { color: inherit !important; background: transparent !important; }
        p, li, blockquote { font-family: inherit !important; font-size: 1em !important; }
        h1, h2, h3, h4 { font-family: 'Playfair Display', Georgia, serif !important; color: inherit !important; line-height: 1.25 !important; }
        a { color: \(theme.lien) !important; }
        img, svg, video { max-width: 100% !important; height: auto !important; }
        """
    }
}

// MARK: - WKWebView

struct EPUBWebVue: UIViewRepresentable {
    let chapitre: URL
    /// Dossier que la vue web a le droit de lire (images, CSS du livre).
    let acces: URL
    let css: String
    @Binding var fraction: Double
    @Binding var saut: Double?
    /// Appelé quand on touche un lien vers un autre fichier du livre.
    let lienInterne: (URL) -> Void

    func makeCoordinator() -> Coordinateur { Coordinateur(fraction: $fraction) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.dataDetectorTypes = []
        let vue = WKWebView(frame: .zero, configuration: config)
        vue.isOpaque = false
        vue.backgroundColor = .clear
        vue.scrollView.backgroundColor = .clear
        vue.navigationDelegate = context.coordinator
        vue.scrollView.delegate = context.coordinator
        context.coordinator.vue = vue
        return vue
    }

    func updateUIView(_ vue: WKWebView, context: Context) {
        let c = context.coordinator
        c.lienInterne = lienInterne

        if c.css != css {
            c.css = css
            appliquer(css: css, a: vue)
        }

        if c.charge != chapitre {
            c.charge = chapitre
            c.fractionEnAttente = saut ?? fraction
            vue.loadFileURL(chapitre, allowingReadAccessTo: acces)
            if saut != nil { DispatchQueue.main.async { saut = nil } }
        } else if let cible = saut {
            // Hors du cycle de mise à jour : defiler() modifie la position liée.
            DispatchQueue.main.async {
                c.defiler(vers: cible)
                saut = nil
            }
        }
    }

    /// Le style est injecté à chaque chargement (script utilisateur)
    /// et appliqué tout de suite à la page affichée.
    private func appliquer(css: String, a vue: WKWebView) {
        guard let data = try? JSONSerialization.data(withJSONObject: css, options: .fragmentsAllowed),
              let litteral = String(data: data, encoding: .utf8) else { return }
        let js = """
        (function() {
          if (!document.head) { return; }
          if (!document.querySelector('meta[name=viewport]')) {
            var m = document.createElement('meta');
            m.name = 'viewport';
            m.content = 'width=device-width, initial-scale=1';
            document.head.appendChild(m);
          }
          var s = document.getElementById('liseuse-style');
          if (!s) { s = document.createElement('style'); s.id = 'liseuse-style'; }
          s.textContent = \(litteral);
          document.head.appendChild(s);
        })();
        """
        let controleur = vue.configuration.userContentController
        controleur.removeAllUserScripts()
        controleur.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        vue.evaluateJavaScript(js)
    }

    final class Coordinateur: NSObject, WKNavigationDelegate, UIScrollViewDelegate {
        weak var vue: WKWebView?
        var charge: URL?
        var css = ""
        var fractionEnAttente: Double = 0
        var lienInterne: ((URL) -> Void)?
        private var fraction: Binding<Double>
        private var restauration = false

        init(fraction: Binding<Double>) { self.fraction = fraction }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let cible = fractionEnAttente
            restauration = true
            // Laisse la page se mettre en forme avant de restaurer la position.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.defiler(vers: cible)
                self?.restauration = false
            }
        }

        /// Liens externes → Safari. Ancre dans le même chapitre → autorisée.
        /// Autre fichier du livre → navigation par chapitre (garde l'état cohérent).
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard action.navigationType == .linkActivated, let url = action.request.url else {
                decisionHandler(.allow)
                return
            }
            guard url.isFileURL else {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            var sansAncre = URLComponents(url: url, resolvingAgainstBaseURL: false)
            sansAncre?.fragment = nil
            let fichier = sansAncre?.url?.standardizedFileURL ?? url
            if fichier.path == charge?.standardizedFileURL.path {
                decisionHandler(.allow)
            } else {
                decisionHandler(.cancel)
                lienInterne?(fichier)
            }
        }

        func defiler(vers cible: Double) {
            guard let scroll = vue?.scrollView else { return }
            let max = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
            let y = max > 0 ? CGFloat(cible) * max : 0
            scroll.setContentOffset(CGPoint(x: 0, y: y - scroll.adjustedContentInset.top), animated: false)
            fraction.wrappedValue = cible
        }

        private func noterPosition(_ scroll: UIScrollView) {
            guard !restauration else { return }
            let max = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
            guard max > 0 else { return }
            let y = scroll.contentOffset.y + scroll.adjustedContentInset.top
            let valeur = Double(min(1, Swift.max(0, y / max)))
            if abs(valeur - fraction.wrappedValue) > 0.005 { fraction.wrappedValue = valeur }
        }

        func scrollViewDidEndDragging(_ scroll: UIScrollView, willDecelerate decelere: Bool) {
            if !decelere { noterPosition(scroll) }
        }

        func scrollViewDidEndDecelerating(_ scroll: UIScrollView) {
            noterPosition(scroll)
        }
    }
}
