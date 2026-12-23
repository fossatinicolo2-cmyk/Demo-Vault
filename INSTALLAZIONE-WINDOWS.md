# Demo Vault su iPhone con Windows

Questa procedura usa GitHub Actions per compilare il progetto SwiftUI su macOS e AltStore Classic per firmare e installare il file con il tuo account Apple gratuito. Non è stato ancora prodotto o firmato un IPA su questo computer. La prima compilazione deve essere verificata su GitHub.

## 1. Compila gratuitamente

1. Crea un repository su GitHub e carica il contenuto della cartella del progetto, inclusa la cartella nascosta `.github`. Non caricare demo musicali o password.
2. I runner standard sono gratuiti per i repository pubblici. Un repository pubblico rende visibile il codice. Per un repository privato controlla prima la quota inclusa e imposta un limite di spesa di zero per evitare addebiti.
3. Apri **Actions → Build Demo Vault iOS → Run workflow** e avvia il lavoro.
4. Quando il lavoro termina con successo, aprilo e scarica l’artefatto **DemoVault-iOS-unsigned**. Estrai lo ZIP scaricato per ottenere `DemoVault-unsigned.ipa`.

Se il lavoro fallisce, apri il passaggio rosso per leggere l’errore. Il progetto non è stato compilato su macOS durante la preparazione su Windows.

## 2. Installa su iPhone

1. Segui la guida ufficiale [AltStore Classic per Windows](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows). Installa i componenti Apple indicati dalla guida e AltServer dal [sito ufficiale](https://altstore.io/).
2. Collega iPhone via USB, sbloccalo e conferma l’abbinamento con Windows se richiesto. Installa AltStore tramite AltServer.
3. Accedi con il tuo account Apple direttamente nella procedura ufficiale di AltServer. Non condividere la password con altre persone.
4. Segui le indicazioni su iPhone per autorizzare il profilo di sviluppo e attivare Modalità sviluppatore, se richiesto.
5. In AltStore scegli **My Apps → +**, seleziona il file IPA trasferito su iPhone tramite iCloud Drive o un’altra posizione accessibile in File. Puoi anche usare le opzioni di apertura di AltStore disponibili sul dispositivo.
6. Apri Demo Vault dalla schermata Home.

## 3. Rinnova la firma

Con un account gratuito il profilo scade dopo circa 7 giorni. Tieni AltServer in esecuzione su Windows e iPhone collegato via USB o sulla stessa rete Wi-Fi per aggiornare la firma in AltStore. Fai il backup delle demo prima di eventuali reinstallazioni.

Apple può applicare limiti agli account gratuiti e alle app attive. Il procedimento non pubblica l’app sull’App Store.

## Fonti

- [GitHub Actions, costi e quote](https://docs.github.com/en/actions/concepts/billing-and-usage)
- [Apple, scadenza dei profili Personal Team](https://developer.apple.com/help/account/basics/about-your-developer-account)
- [AltStore Classic, guida Windows](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows)
