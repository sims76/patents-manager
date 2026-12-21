# Patents Manager — Backend (Laravel)

Backend REST per la gestione di invenzioni e depositi brevettuali di un ateneo
(vedi `../docs/Specifiche.txt`). Stack: Laravel 13 + Sanctum (token API),
SQLite per lo sviluppo, MySQL/PostgreSQL configurabili per la produzione.

## Setup

```bash
cd backend
composer install
copy .env.example .env      # oppure: cp .env.example .env
php artisan key:generate
php artisan migrate --seed  # DB SQLite incluso in .env di default
php artisan serve           # http://127.0.0.1:8000
```

Per MySQL/PostgreSQL in produzione: impostare `DB_CONNECTION`, `DB_HOST`,
`DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` in `.env`.

L'utente admin di esempio (creato dal seed): `admin@example.com` / `password`.

Configurazioni:
- `NORMAL_USER_VISIBILITY_MONTHS` (default `18`): soglia di visibilità per gli
  utenti normali — vedono solo i depositi antecedenti alla soglia calcolata
  dalla data di priorità (filingDate del deposito o il filingDate massimo tra
  i depositi della stessa invenzione).

## Autenticazione e RBAC

- `POST /api/login` `{email, password}` → `{token}` (Sanctum).
- Tutte le rotte richiedono `Authorization: Bearer <token>` (tranne `/api/login`).
- **Admin** (`users.role = admin`): CRUD completo su tutte le entità.
- **Utente normale**: sola lettura; le scritture rispondono `403`.
  Inoltre vede solo i depositi "datati" (> soglia mesi dalla data di priorità).

## Endpoint principali

| Area | Route |
|---|---|
| Auth | `POST /api/login`, `GET /api/me`, `POST /api/logout` |
| Dashboard | `GET /api/dashboard` (scadenze upcoming + attività) |
| Depositati | `/api/patents` (+ `/{id}/step`, `/{id}/dissociate`, `/{id}/applicants`) |
| Invenzioni | `/api/inventions` (+ `/{id}/inventors`, `/{id}/referente`, `/{id}/step`, `/{id}/files`) |
| Scadenze | `GET /api/scadenze/upcoming`, CRUD `/api/scadenze` |
| Costi | `/api/costs` (CRUD) |
| Note | `/api/notes` (versionata: l'update declassa la precedente) |
| Allegati | `GET/POST /api/inventions/{id}/files`, `DELETE /api/files/{id}` |
| Anagrafiche | `/api/inventors` (+`/autocomplete`), `/api/applicants`, `/api/consultants`, `/api/patent-service-firms` |
| Lookup | `/api/steps`, `/api/structures`, `/api/inventor-roles`, `/api/patent-procedures` |
| Statistiche | `GET /api/stats/patents`, `GET /api/stats/structure-quotas`, `GET /api/stats/inventors` |
| Attività | `GET /api/activity` |
| Strutture | `GET /api/structures/{id}/inventions` |

Le scritture (POST/PUT/DELETE) sono protette dal middleware `admin`.

## Regole di business implementate

- Scadenze automatiche alla creazione del deposito e al cambio di filingDate:
  nazionale/ITA → Estensione (+12m), Replica Search Report (+21m), 16
  Mantenimenti (anni 4–19); PCT → Nazionalizzazione (+18m).
- Cambio fase invenzione/deposito: log in `log_steps` con la fase precedente;
  il cambio fase deposito chiude il costo corrente (`corrente = 0`).
- Costi: se `affidamento = false` vengono azzerati studio/importo fatturato.
- Titolari: quota 0–100, referente esclusivo per deposito.
- Dissociazione deposito: `invention_id → NULL` (nessuna cancellazione).
- Invenzione senza depositi: `hasPatents` gestito automaticamente.

## Test

```bash
php artisan test
```

`tests/Feature/PatentVisibilityTest.php` copre: RBAC (403 scritture viewer),
filtro 18 mesi (lista e dettaglio), generazione e ricalcolo scadenze, slug
invenzione.

## Roadmap

- App nativa macOS in Swift (client) — non ancora avviata.
- Seed completi di step/strutture/ruoli da definire con l'utente (spec §9).
- Export CSV (spec §6.6) — non ancora implementato.
