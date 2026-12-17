import SwiftUI

struct MarquePagesView: View {
    @Binding var livre: Livre
    let libellePosition: (MarquePage) -> String
    let aller: (MarquePage) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if livre.marquePages.isEmpty {
                    ContentUnavailableView("Aucun marque-page",
                                           systemImage: "bookmark",
                                           description: Text("Touche le ruban en haut de l'écran pour marquer ta page."))
                } else {
                    List {
                        ForEach(livre.marquePages.sorted { ($0.position, $0.fraction) < ($1.position, $1.fraction) }) { marque in
                            Button {
                                aller(marque)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(marque.libelle)
                                        .font(.texte(17))
                                    Text("\(libellePosition(marque)) · \(marque.date.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    livre.marquePages.removeAll { $0.id == marque.id }
                                } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Marque-pages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}
