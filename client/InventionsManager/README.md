# InventionsManager — client macOS nativo (SwiftUI)

App nativa per la gestione e consultazione delle invenzioni e dei depositi brevettuali,
collegata al backend Laravel tramite API REST (autenticazione Sanctum a token bearer).

## Requisiti

- macOS 13 o superiore
- Swift 5.9+ (Xcode Command Line Tools o Xcode completo; il framework Charts è incluso)
- Backend Patents_Manager in esecuzione (di default `http://127.0.0.1:8000`)

## Avvio del backend

```bash
cd ../../backend
php artisan serve
```

## Build e avvio del client

```bash
swift build
.build/debug/InventionsManager
```

oppure, da Xcode, aprire `Package.swift` come progetto e premere Run.

> Nota: `-parse-as-library` in `Package.swift` è necessario per usare l'attributo
> `@main` in un executableTarget SPM.

## Configurazione

L'URL del backend è definito in `Sources/APIClient.swift` (`baseURL`).
Il token di sessione viene salvato negli UserDefaults dell'app (chiave `pm_token`).

## Funzionalità

- **Login** con credenziali del backend; il ruolo (admin/utente) determina i permessi:
  gli admin possono creare e modificare, gli utenti normali sono in sola lettura.
- **Dashboard** con statistiche, scadenze dei prossimi due mesi e attività recenti.
- **Elenci con ricerca** per invenzioni, depositi, inventori, strutture, titolari,
  studi, consulenti e scadenze.
- **Schede di dettaglio navigate** (ogni entità è un collegamento cliccabile):
  - Invenzione → inventori, strutture di riferimento, depositi, note, allegati
  - Depositazione → invenzione, tipologia, fase, studio, titolari, scadenze, note
  - Inventore → struttura, ruolo, invenzioni e depositi di cui è inventore
  - Struttura → inventori afferenti, invenzioni e depositi collegati
  - Titolare → invenzioni e depositi di cui è titolare
- **Dashboard depositi**: statistiche per anno, settore, struttura e ambito
  (nazionale/internazionale, da `patent_procedures.procedure_kind`), grafici a barre
  cliccabili con tabella di dettaglio; calcolo cumulativo del portfolio a una data
  (totale, concessi, abbandonati, ancora in vita).
- **Dashboard inventori**: statistiche per anno, struttura, settore e ruolo con
  istogrammi bicolore maschi/femmine, cliccabili per il dettaglio.
- **Form per invenzioni e depositi** (nuova/ modifica) riservati agli admin.

## Struttura del codice

| File | Contenuto |
|---|---|
| `Sources/APIClient.swift` | Client HTTP, gestione token, errori 401/422 |
| `Sources/Models.swift` | Modelli Codable con decoding tollerante (snake/camelCase) |
| `Sources/AppStore.swift` | Stato condiviso (liste, cache connessioni, CRUD) |
| `Sources/Theme.swift` | Tema, componenti UI riutilizzabili, `EntityLink` |
| `Sources/App.swift` | Entry point, login, sidebar e routing |
| `Sources/ListViews.swift` | Viste elenco con ricerca |
| `Sources/DetailViews.swift` | Dashboard, statistiche, schede di dettaglio |
| `Sources/Forms.swift` | Form di creazione/modifica per admin |