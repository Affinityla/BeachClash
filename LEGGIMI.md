# Beach Clash: app nativa iOS (Swift + SpriteKit)

Versione 0.1: partita 1v1 contro il bot, 8 carte, 3 ombrelloni per lato, ghiaccioli, supplementari e coach a fine partita.

## Struttura

- `ios/BeachClash/BeachClashApp.swift`: avvio dell'app (SwiftUI + SpriteView)
- `ios/BeachClash/GameScene.swift`: tutto il gioco (arena, unità, torri, bot, coach)
- `ios/BeachClash/Models.swift`: carte, statistiche, entità
- `ios/BeachClash/Art.swift`: grafica disegnata in codice (niente immagini esterne)
- `ios/project.yml`: progetto Xcode (generato da XcodeGen sul Mac di GitHub)
- `.github/workflows/build-ios.yml`: compila l'app e crea `BeachClash.ipa`

## Compilare senza Mac (GitHub Actions)

1. Su GitHub crea un repository nuovo, per esempio `BeachClash` (va bene privato).
2. Estrai questo zip sul PC e carica tutto il contenuto della cartella, comprese `.github` e `ios`, con **Add file → Upload files**. Poi premi **Commit changes**.
3. Apri la scheda **Actions**: parte da sola "Compila Beach Clash per iPhone" e dura circa 5-10 minuti.
4. A build verde, apri l'esecuzione e scarica **BeachClash-ipa** in fondo alla pagina. Dentro lo zip c'è `BeachClash.ipa`.

## Installare sull'iPhone dal PC Windows (Sideloadly)

1. Installa **iTunes** e **iCloud** dal sito Apple, nella versione per Windows e non quella del Microsoft Store. Poi installa **Sideloadly** (sideloadly.io).
2. Collega l'iPhone con il cavo, trascina `BeachClash.ipa` in Sideloadly, inserisci il tuo Apple ID e premi **Start**.
3. Sull'iPhone apri Impostazioni → Generali → VPN e gestione dispositivi e autorizza il tuo Apple ID. Su iOS 16 e successivi attiva anche Impostazioni → Privacy e sicurezza → Modalità sviluppatore.
4. Con un Apple ID gratuito l'app dura 7 giorni: per rinnovarla rifai il punto 2.
