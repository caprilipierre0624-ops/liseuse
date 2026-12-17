# Liseuse

Une app iPhone et iPad (SwiftUI, iOS 17 ou plus) pour lire tes **ePub et PDF sans DRM**, aux couleurs Pierroshownfire.

## Fonctions

- **Bibliothèque** en grille, avec couvertures, barre de progression et recherche par titre ou auteur. Les derniers livres lus s'affichent en premier.
- **Import** depuis l'app Fichiers (bouton « + », plusieurs livres d'un coup) ou via « Ouvrir dans Liseuse » depuis Safari, Mail, etc.
- **Lecteur ePub** : chapitre par chapitre, taille du texte réglable, thèmes Crème, Sépia et Nuit. La table des matières est cliquable, et le livre se rouvre au chapitre et vers l'endroit où tu t'étais arrêté.
- **Lecteur PDF** : pages tournées comme un livre, zoom, reprise à la dernière page.
- **Marque-pages** : touche le ruban pour en poser un, la liste pour y revenir, et balaie une ligne vers la gauche pour la supprimer.
- **Hors ligne** : tout reste sur le téléphone, rien n'est envoyé ailleurs.

Les livres protégés par DRM (achetés sur Apple Books, Kindle, Fnac/Kobo…) sont refusés avec un message clair. L'app ne contourne aucune protection.

## Où trouver des livres gratuits

- Gallica (BnF) : gallica.bnf.fr
- Wikisource : fr.wikisource.org
- Ebooks libres et gratuits : ebooksgratuits.com
- Project Gutenberg : gutenberg.org
- La bibliothèque de ta ville (prêt numérique), via son app

## Compiler l'app

> Ce code a été écrit sous Windows et n'a encore jamais été compilé. La première compilation dans Xcode peut faire apparaître quelques erreurs à corriger.

Il faut **un Mac avec Xcode 15 ou plus**. Apple ne permet pas de compiler une app iPhone sous Windows.

1. Copie le dossier `Liseuse` sur le Mac.
2. Installe XcodeGen, qui crée le projet Xcode à partir de `project.yml` :
   ```
   brew install xcodegen
   ```
3. Dans le dossier `Liseuse`, lance :
   ```
   xcodegen generate
   open Liseuse.xcodeproj
   ```
4. Xcode télécharge tout seul la bibliothèque ZIPFoundation, qui sert à ouvrir les ePub.
5. Dans **Signing & Capabilities**, choisis ton équipe : ton identifiant Apple suffit, c'est gratuit. Si Xcode refuse l'identifiant `com.pierroshownfire.liseuse`, change-le.
6. Branche ton iPhone, choisis-le en haut de Xcode, puis appuie sur ▶︎.
   Sur l'iPhone, autorise ensuite le développeur dans Réglages → Général → VPN et gestion de l'appareil. Active aussi le Mode développeur (Réglages → Confidentialité et sécurité).

Avec un compte Apple gratuit, l'app installée expire au bout de 7 jours : il suffit de la relancer depuis Xcode. Le compte développeur payant (99 €/an) garde l'app un an et permet TestFlight.

## Sans Mac : Codemagic + Sideloadly (gratuit)

Le fichier `codemagic.yaml` compile l'app sur un Mac de Codemagic et produit `Liseuse-non-signee.ipa`. Le forfait gratuit de Codemagic donne 500 minutes de compilation par mois, et une compilation prend environ 5 à 10 minutes.

1. **GitHub :** mets ce dossier dans un dépôt privé.
2. **Codemagic :** crée un compte sur codemagic.io avec « Sign up with GitHub ». Clique sur **Add application**, choisis GitHub, puis le dépôt `liseuse`. Pour le type de projet, choisis **iOS App** (ou « Other »). Codemagic lit alors `codemagic.yaml`.
3. **Start new build :** choisis le workflow **Liseuse — IPA non signée**, puis la branche `main`. Ensuite, chaque envoi sur `main` relance une compilation.
4. **Télécharger :** à la fin, récupère `Liseuse-non-signee.ipa` dans les **Artifacts** du build. Si la compilation échoue, ouvre l'étape en rouge et copie le message d'erreur.
5. **Installer sur l'iPhone depuis Windows :**
   - Installe **iTunes** (version du site d'Apple, pas celle du Microsoft Store) et **Sideloadly** (sideloadly.io).
   - Branche l'iPhone en USB, puis glisse l'IPA dans Sideloadly.
   - Entre ton identifiant Apple dans Sideloadly : c'est lui qui signe l'app.
   - Sur l'iPhone, autorise ton identifiant dans Réglages → Général → VPN et gestion de l'appareil. Active aussi le Mode développeur (Réglages → Confidentialité et sécurité).

Avec un identifiant Apple gratuit, l'app expire au bout de 7 jours. Sideloadly peut la re-signer automatiquement si le PC reste allumé et l'iPhone sur le même Wi-Fi.

## Polices (facultatif)

Pour retrouver les vraies polices Pierroshownfire, télécharge-les sur Google Fonts et place ces fichiers dans `Liseuse/Liseuse/Polices/` avant de lancer `xcodegen generate` :

- `PlayfairDisplay-Black.ttf`
- `EBGaramond-Regular.ttf`
- `EBGaramond-Italic.ttf`

Sans ces fichiers, l'app utilise les polices système.

## Organisation du code

| Fichier | Rôle |
|---|---|
| `LiseuseApp.swift` | Point d'entrée, « Ouvrir dans Liseuse » |
| `Theme/Theme.swift` | Palette, polices, thèmes de lecture |
| `Modeles/Livre.swift` | Livre et marque-page |
| `Stockage/Bibliotheque.swift` | Liste des livres, sauvegarde dans `bibliotheque.json` |
| `Stockage/Importeur.swift` | Copie des fichiers, détection des DRM, couvertures |
| `Stockage/EPUBParser.swift` | Lecture du format ePub (titre, auteur, chapitres) |
| `Vues/BibliothequeView.swift` | Grille des livres |
| `Vues/LecteurEPUBView.swift` | Lecteur ePub (WKWebView) |
| `Vues/LecteurPDFView.swift` | Lecteur PDF (PDFKit) |
| `Vues/MarquePagesView.swift` | Liste des marque-pages |
