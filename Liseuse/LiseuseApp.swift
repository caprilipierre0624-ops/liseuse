import SwiftUI

@main
struct LiseuseApp: App {
    @StateObject private var bibliotheque = Bibliotheque()

    var body: some Scene {
        WindowGroup {
            BibliothequeView()
                .environmentObject(bibliotheque)
                .tint(Palette.laiton)
                // « Ouvrir dans Liseuse » depuis Fichiers, Mail, Safari…
                .onOpenURL { url in
                    bibliotheque.importer([url])
                }
        }
    }
}
