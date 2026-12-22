# Dashboard del fotografo

*[Read in English](README.md)*

Ogni foto si porta dietro il diaframma, il tempo, gli ISO e la focale con cui l'hai scattata. Questa app per computer li legge da un'intera cartella e ti fa vedere come fotografi: a che focali usi davvero uno zoom, fin dove alzi gli ISO, quanto spesso scatti a tutta apertura.

![Gli ISO usati con uno zoom, come istogramma e come radar](docs/iso.png)

*Le foto di queste schermate sono inventate.*

Nel menu a sinistra scegli quali foto guardare: tutte, quelle di una macchina, quelle di un obiettivo, oppure un obiettivo montato su una macchina precisa. In alto scegli il dato.

Diaframma, tempi e ISO si leggono a passi di uno stop, mezzo stop o un terzo. La focale può essere quella scritta sull'obiettivo o quella equivalente al full frame, che serve per confrontare macchine con sensori diversi.

Nei dati incrociati i valori si guardano a coppie. Focale e tempo insieme, per esempio, ti dicono se a 200 mm stai scattando troppo lento.

![Quattro heatmap che incrociano focale, diaframma, ISO e tempo](docs/incroci.png)

Barre, pallini e caselle si cliccano: si apre l'elenco delle foto che stanno dietro a quel numero, con nome e cartella, così le ritrovi.

Non c'è nessun grafico su quante foto fai al mese. Quello dipende da quanto tempo libero hai, non da come scatti.

## Foto di altre persone

Se nella cartella ci sono anche le foto di un amico, falserebbero i conti. Per questo al primo avvio l'app le divide per macchina e per firma, cioè il nome dell'autore salvato nella foto, e ti chiede quali considerare. Se più avanti compare una macchina o una firma nuova, te lo chiede di nuovo.

Se hai prestato la macchina senza cambiare la firma, invece, quelle foto risultano tue e l'app non può accorgersene.

## Scaricarla

Per Linux (x86-64) scarica [dashboard-fotografo-linux.tar.gz](https://github.com/LateralHen/dashboard-fotografo/releases/latest/download/dashboard-fotografo-linux.tar.gz), estrailo e lancia `./installa.sh`: l'app compare nel menu delle applicazioni. Con `./installa.sh togli` la rimuovi. Se non vuoi installare niente, nella stessa cartella puoi aprire direttamente `dashboard_fotografo`.

Per Windows scarica [dashboard-fotografo-windows.zip](https://github.com/LateralHen/dashboard-fotografo/releases/latest/download/dashboard-fotografo-windows.zip), estrai tutta la cartella e apri `Dashboard del fotografo.exe`. L'app non è firmata, quindi Windows può avvisarti che non la riconosce: scegli "Ulteriori informazioni" e poi "Esegui comunque".

Le versioni precedenti sono nella [pagina delle release](https://github.com/LateralHen/dashboard-fotografo/releases). La uso su Fedora; quella per Windows viene compilata e avviata in automatico su GitHub, ma non l'ho ancora usata su un PC vero.

### Su Mac

Non c'è un file da scaricare, perché non ho un Mac su cui compilarla e provarla. Il codice però è lo stesso e puoi farlo tu. Servono [Flutter](https://docs.flutter.dev/platform-integration/macos/setup) 3.50 o successivo e Xcode:

```sh
git clone https://github.com/LateralHen/dashboard-fotografo.git
cd dashboard-fotografo
flutter build macos --release
open build/macos/Build/Products/Release
```

Si apre la cartella con l'app: trascinala in Applicazioni. Se qualcosa non va, [scrivimelo](https://github.com/LateralHen/dashboard-fotografo/issues).

## Cosa legge

L'ho provata con foto Canon in CR3, CR2 e JPG. Il lettore è scritto anche per NEF, ARW, DNG, RAF, ORF, RW2 e PEF, ma non ho file di quelle marche con cui verificarlo. Se usi Nikon, Sony, Fujifilm o altro e qualcosa non torna, [apri una segnalazione](https://github.com/LateralHen/dashboard-fotografo/issues) dicendomi macchina e obiettivo.

Gli HEIC dei telefoni non sono supportati. Se di uno scatto hai sia il RAW sia il JPG, conta una volta sola. Quando a una foto manca un dato, resta fuori solo dal grafico di quel dato.

Le foto vengono aperte in sola lettura e l'app non usa la rete. Sul disco salva soltanto le tue scelte, in un piccolo file di preferenze.

## Leggere il radar

Con "Centro allargato" acceso, la distanza dal centro segue la radice quadrata del valore. Senza, se scatti quasi sempre agli stessi ISO vedresti una punta sola e tutto il resto schiacciato nel mezzo. Cambia solo il disegno: percentuali e numero di foto restano quelli veri.

## Lavorare sul codice

Per avviarla dai sorgenti, con Flutter e gli strumenti desktop del tuo sistema già installati:

```sh
flutter run -d linux
```

Su Windows e Mac l'ultima parola diventa `windows` o `macos`.

`flutter test` controlla i conti. Per provarli anche sulle tue foto:

```sh
FOTO=~/Pictures flutter test
```

Le schermate di questa pagina si rifanno con `flutter test tool/schermate.dart`.

Ogni tag `v*` fa partire una [GitHub Action](.github/workflows/release.yml) che compila per Linux e Windows e pubblica la release.

## Licenza

Copyright © 2026 Emiliano Moriconi.

Il codice è distribuito con licenza [GNU GPL v3.0](LICENSE): puoi usarlo, modificarlo e ridistribuirlo, ma le versioni modificate che distribuisci devono restare aperte con la stessa licenza. Il carattere Barlow ha la sua, la [SIL Open Font License](font/OFL.txt).
