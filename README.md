# Patents_Manager

Sistema per la gestione e consultazione di **invenzioni, depositi brevettuali, inventori,
strutture e titolari**, composto da:

- **Backend API REST** — PHP 8.3+ / Laravel 13, autenticazione Sanctum a token, MySQL
  (schema di produzione `invenzioni_laravel`) o SQLite.
- **Client desktop macOS** — Swift 5.9+ / SwiftUI, con dashboard, grafici cliccabili,
  schede di dettaglio navigate e form di inserimento per gli admin.

> 📖 Guida completa al deploy: [deploy.md](deploy.md)

## Funzionalità

### Consultazione e navigazione
- **Elenci con ricerca** per invenzioni, depositi, inventori, strutture, titolari,
  studi di consulenza e scadenze.
- **Schede di dettaglio navigate**: ogni entità è un collegamento cliccabile e mostra
  anche le entità connesse:
  - *Invenzione* → inventori, strutture di riferimento, depositi, note, allegati
  - *Deposito* → invenzione, tipologia/procedura, fase, studio, titolari, scadenze
  - *Inventore* → struttura, ruolo, invenzioni e depositi di cui è inventore
  - *Struttura* → inventori afferenti, invenzioni e depositi collegati
  - *Titolare* → invenzioni e depositi di cui è titolare

### Dashboard e statistiche
- **Dashboard depositi**: istogrammi per anno, ambito (nazionale/internazionale calcolato
  dalla tipologia di procedura), settore e struttura; **click su una barra → tabella di
  dettaglio** dei depositi conteggiati.
- **Form portfolio a data**: inserisci una data e ottieni la situazione cumulativa del
  portafoglio (depositi totali fatti, concessi, abbandonati, ancora in vita).
- **Dashboard inventori**: statistiche per anno, struttura, settore e ruolo con
  **istogrammi bicolore maschi/femmine**, click → dettaglio degli inventori conteggiati.

### Permessi
- Ruoli: `admin` (creazione/modifica) e `user` (sola lettura), definiti dalla colonna
  `role` della tabella `users`.

## Architettura

```mermaid
flowchart LR
    subgraph Mac["macOS"]
        UI[Client SwiftUI<br/>InventionsManager]
    end
    subgraph Server["Backend"]
        API[API REST Laravel<br/>:8000]
        AUTH[Auth Sanctum<br/>token bearer]
    end
    DB[(MySQL / SQLite<br/>invenzioni_laravel)]

    UI -- "HTTPS/HTTP + Bearer token" --> API
    API --> AUTH
    API --> DB
```

## Modello dati (entità principali)

```mermaid
erDiagram
    INVENTIONS ||--o{ PATENTS : "depositi"
    INVENTIONS }o--o{ INVENTORS : "inventori"
    INVENTORS }o--|| STRUCTURES : "struttura"
    PATENTS }o--|| PATENT_PROCEDURES : "tipologia (nazionale/centralizzata)"
    PATENTS }o--o{ APPLICANTS : "titolari"
    PATENTS }o--|| FIRM : "studio di consulenza"
    PATENTS ||--o{ DEADLINES : "scadenze"
    STRUCTURES ||--o{ INVENTORS : "afferenti"

    INVENTIONS {
        int id
        string title
        string abstract
    }
    PATENTS {
        int id
        int invention_id
        int tipologia_id
        date filingDate
        date grantDate
        date withdrawDate
        bool alive
    }
    PATENT_PROCEDURES {
        int id
        string procedure_kind "nazionale | centralizzata"
        string procedure_name "ITA, EPO, PCT, NAZIONALIZZAZIONE, ESTERA"
    }
    INVENTORS {
        int id
        string nome
        string cognome
        string genere "M | F"
        int structure_id
        string role_id
    }
    STRUCTURES {
        int id
        string nome
    }
```

## Avvio rapido

### Backend

```bash
cd backend
composer install
cp .env.example .env        # configura DB_CONNECTION, credenziali MySQL
php artisan key:generate    # se .env.example non ha APP_KEY
php artisan serve           # http://127.0.0.1:8000
```

> Su un MySQL già popolato col dump di produzione: aggiungi **solo** la colonna
> RBAC, non eseguire `php artisan migrate`:
> ```sql
> ALTER TABLE users ADD COLUMN role VARCHAR(255) NOT NULL DEFAULT 'user';
> CREATE INDEX users_role_index ON users (role);
> ```

### Client (macOS)

```bash
cd client/InventionsManager
swift build
.build/debug/InventionsManager
```

Il client punta di default a `http://127.0.0.1:8000`; per un backend remoto modifica
`baseURL` in `Sources/APIClient.swift` e ricompila.

## Struttura del repository

```
├── backend/                    API Laravel
│   ├── app/Http/Controllers/Api/   Controller REST (auth, anagrafiche, statistiche)
│   ├── database/migrations/        Schema + allineamento al dump di produzione
│   └── routes/api.php              Rotte API (auth:sanctum)
├── client/InventionsManager/   App macOS SwiftUI
│   └── Sources/                    Models, AppStore, APIClient, Theme, Viste
├── docs/Specifiche.txt         Specifiche funzionali
└── deploy.md                   Guida al deploy (Windows → macOS, MySQL, login)
```

## License

Uso interno / privato.