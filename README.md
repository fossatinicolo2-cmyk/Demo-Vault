# Demo Vault

## Da Windows a iPhone

È inclusa una versione web installabile sulla schermata Home, utilizzabile senza Mac.

La versione web include una libreria a griglia o elenco, copertine animate, un lettore espandibile e una forma d’onda interattiva quando l’audio può essere decodificato. Le animazioni rispettano l’impostazione di sistema per la riduzione del movimento.

Se avevi già installato la versione precedente, riapri la pagina in Safari e aggiornala. Con il server locale attivo, chiudi e riapri Demo Vault per caricare le modifiche.

1. Collega Windows e iPhone alla stessa rete Wi-Fi privata.
2. Su Windows apri `Avvia-DemoVault.bat`. Lascia aperta la finestra.
3. Su iPhone apri Safari e visita uno degli indirizzi mostrati nella finestra, per esempio `http://192.168.1.50:8765/`.
4. In Safari tocca Condividi → Aggiungi alla schermata Home.
5. Apri Demo Vault dalla nuova icona e crea il primo album. Per aggiungere audio usa Importa e seleziona i file dall’app File.

Se Windows chiede l’accesso alla rete, consenti la sola rete privata. Se la pagina non si apre, verifica che i dispositivi siano sulla stessa rete e che la rete non isoli i dispositivi. Puoi provare un altro degli indirizzi mostrati.

Con questo collegamento locale il computer deve restare acceso e il programma di avvio deve restare aperto per caricare l’app. Album e audio sono salvati sul dispositivo nel browser. Il pulsante Backup permette di esportare e ripristinare una copia della libreria. La memoria del browser può essere rimossa dal sistema o cancellata dalle impostazioni, quindi conserva un backup.

Per l’apertura offline serve pubblicare il contenuto della cartella `web` su un sito HTTPS. Dopo il primo caricamento completo il service worker conserva i file dell’app. Il server locale incluso usa HTTP e non abilita questa funzione. L’app web non è un pacchetto IPA.

## Versione iOS nativa

Il progetto Xcode rimane disponibile per chi dispone di un Mac.

App iOS in SwiftUI per raccogliere e ascoltare demo musicali.

## Funzioni

- Crea album con nome e copertina dalla libreria Foto.
- Modifica nome e copertina in qualsiasi momento.
- Importa più file audio dall’app File, senza un limite imposto al numero di tracce.
- Ascolta, metti in pausa e sposta il punto di riproduzione.
- Rinomina ed elimina tracce e album.
- Cerca album per nome.

I file importati vengono copiati nello spazio locale dell’app. L’originale rimane in File. Lo spazio disponibile sul dispositivo e i formati audio supportati da iOS determinano quali file si possono importare. Non è prevista la sincronizzazione tra dispositivi.

## Avvio su iPhone

Serve un Mac con Xcode 15 o successivo e un dispositivo o simulatore con iOS 17 o successivo.

1. Apri `DemoVault.xcodeproj` in Xcode.
2. Seleziona il progetto DemoVault e la scheda Signing & Capabilities.
3. Scegli il tuo team Apple. Se necessario, cambia il Bundle Identifier con uno univoco.
4. Seleziona un iPhone o un simulatore e premi Run.

Per importare una demo sul simulatore, aggiungi il file audio all’app File del simulatore. Su iPhone puoi scegliere i file da iCloud Drive o da altre posizioni disponibili in File.

## Verifica

Il progetto è stato preparato su Windows. La compilazione e la prova su dispositivo richiedono Xcode su macOS.
