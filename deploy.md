# Guida al deploy — Patents_Manager (backend Laravel + client macOS)

Il progetto è composto da due parti indipendenti:

| Componente | Technology | Cartella |
|---|---|---|
| Backend API REST | PHP 8.3+ / Laravel 13 (Sanctum per il login a token) | `backend/` |
| Client desktop | Swift 5.9+ / SwiftUI (macOS 13+) | `client/InventionsManager/` |

Le due parti comunicano via HTTP: il client chiama il backend su `http://127.0.0.1:8000`
(configurabile in `client/InventionsManager/Sources/APIClient.swift`, costante `baseURL`).

---

## 1) Spostare il backend su un altro computer

**Sì, è sufficiente copiare l'intera cartella `backend/`** (comprende anche `vendor/`,
quindi NON serve Composer sul computer di destinazione), a meno di un caso: se la
destinazione è Windows e la sorgente è macOS (o viceversa), ricopia con
`composer install` perché alcune dipendenze contengono binari specifici per sistema
operativo. Copiando tra due macchine dello stesso tipo la copia diretta basta.

### Caso specifico: sviluppo su Windows → esecuzione su macOS

Nel tuo scenario (backend sviluppato su Windows, provato su macOS) la procedura è:

1. Copia l'intera cartella `backend/` sul Mac (anche via rete, chiavetta o git —
   ma attenzione: se usi git, `vendor/` è tipicamente ignorato dal `.gitignore`,
   quindi copia la cartella direttamente anziché clonare il repo).
2. Installa PHP 8.3+ sul Mac: `brew install php@8.3` (Homebrew).
3. Installa MySQL sul Mac se il DB deve girare lì (`brew install mysql`) e importa il
   dump, oppure — più semplice per provare — lascia SQLite (vedi sotto).
4. **Esegui `composer install` una volta sul Mac** dentro `backend/`: è il passaggio
   che rifà i binari nativi per macOS. Serve avere Composer (`brew install composer`).
   Se non vuoi installarlo, la copia di `vendor/` tra Windows e macOS di solito
   funziona lo stesso perché Laravel non dipende da estensioni PHP compilate per OS —
   ma `composer install` è la strada sicura.
5. Poi segui la procedura standard (`.env`, ALTER su MySQL o migrate su SQLite,
   `php artisan serve`).

### Requisiti sul nuovo computer

- **PHP 8.3 o superiore**, con le estensioni richieste da Laravel (estensioni già
  incluse nelle distribuzioni standard: `pdo`, `mbstring`, `openssl`, `tokenizer`,
  `xml`, `ctype`, `json`, `curl`, `fileinfo`, `bcmath`).
  - Windows: scarica da https://windows.php.net/download (TS build) oppure usa XAMPP/Laragon.
  - macOS: `brew install php@8.3`.
- **Un database**: MySQL (consigliato, coincide con la struttura di produzione) oppure
  SQLite (configurazione di default, zero configurazione).

### Procedura

1. Copia la cartella `backend/` sul nuovo computer (es. `C:\Patents_Manager\backend`).

2. Configura l'ambiente: apri `backend/.env` (se non esiste, copia `.env.example` in `.env`)
   e verifica:
   - `APP_KEY` — già presente nel file; va benissimo anche se lo copii, è lo stesso
     applicativo. Se per qualche motivo non c'è, rigenera con `php artisan key:generate`.
   - **Se usi SQLite** (default, non serve installare nulla):
     ```
     DB_CONNECTION=sqlite
     ```
     poi crea il file del database vuoto (vuoto, non con dati):
     ```
     type nul > database\database.sqlite      # Windows
     touch database/database.sqlite           # macOS/Linux
     ```
   - **Se usi MySQL** (es. il DB di produzione o locale):
     ```
     DB_CONNECTION=mysql
     DB_HOST=127.0.0.1
     DB_PORT=3306
     DB_DATABASE=invenzioni_laravel
     DB_USERNAME=root
     DB_PASSWORD=la-tua-password
     ```

3. Prepara lo schema:
   - **SQLite nuovo di zecca** (consigliato per la prima prova, non serve installare
     nulla):
     ```
     php artisan migrate --seed
     ```
     e verifica i permessi (su macOS/Linux, dopo aver copiato da Windows):
     ```
     chmod -R 775 storage bootstrap/cache
     ```
   - **MySQL già contenente il dump di produzione** (tabella `invenzioni_laravel` creata
     dallo script SQL): **non usare Laravel per lo schema** — esegui direttamente in
     MySQL l'unica differenza necessaria, la colonna `role` per il RBAC del client:
     ```sql
     ALTER TABLE users ADD COLUMN role VARCHAR(255) NOT NULL DEFAULT 'user';
     CREATE INDEX users_role_index ON users (role);
     ```
     > Nota: sul DB MySQL **non** eseguire `php artisan migrate` (nemmeno la singola
     > migrazione "role"): le migrazioni Laravel sono pensate per creare lo schema da
     > zero, mentre il dump ha già tutte le tabelle. L'`ALTER` manuale è l'unico
     > passaggio richiesto. Anche in questo caso, dopo la copia, verifica i permessi:
     > `chmod -R 775 storage bootstrap/cache`.

4. Avvia il server:
   ```
   php artisan serve
   ```
   Il backend resta in ascolto su `http://127.0.0.1:8000`.

5. Verifica: apri nel browser `http://127.0.0.1:8000/api/patent-procedures` — dovresti
   ricevere un errore 401 JSON (non hai il token). Rispondere con 401 invece di
   "pagina non trovata" conferma che il backend gira.

---

## 2) Come funziona il login (e la questione "utente Simone")

### Meccanismo

- Login: `POST /api/login` con `{email, password}` → il backend confronta la password
  con `Hash::check` (hash bcrypt) e rilascia un **token Sanctum**.
- Il client salva il token (UserDefaults, chiave `pm_token`) e lo allega a ogni richiesta
  come header `Authorization: Bearer <token>`. Tutte le API sono protette da `auth:sanctum`.
- Il **ruolo** è la colonna `role` della tabella `users`: `admin` (può creare/modificare)
  oppure `user` (sola lettura). Il client riceve il ruolo al login e abilita i form
  di inserimento/modifica solo per gli admin.

### L'utente Simone nel DB: funziona così com'è?

**No, non direttamente — servono due piccoli adattamenti**, perché la tabella `users`
del dump di produzione ha una struttura diversa da quella che il backend Laravel usa:

| Dump MySQL (produzione) | Backend Laravel (atteso) |
|---|---|
| `username` (NOT NULL, unique) | non presente |
| `is_admin` tinyint(1) | non presente |
| — | `role` varchar (`'user'` / `'admin'`) ← aggiunta dalla migrazione Laravel |

Il dump contiene inoltre solo la **struttura** della tabella `users`, senza righe:
l'utente Simone va quindi inserito (o verificato che esista nel tuo DB reale) con:

- `email` — un indirizzo email valido (è l'identificativo di login);
- `password` — hash **bcrypt** (puoi ottenerlo, ad esempio, da
  `php artisan tinker`: `User::create(['name'=>'Simone','email'=>'...','password'=>'segreto','role'=>'admin']);`
  — Laravel cifra la password automaticamente);
- `role = 'admin'` (la colonna aggiunta dalla migrazione).

Se nel tuo DB MySQL Simone esiste già con `is_admin = 1`, dopo aver aggiunto la
colonna `role` (vedi sezione 1) basta:
```sql
UPDATE users SET role = 'admin' WHERE is_admin = 1;
```
Il campo `username` del dump non è usato dal backend, quindi può anche restare vuoto
dopo l'aggiunta della colonna `role` — purché sia un campo che ammette stringa vuota
(è NOT NULL senza default: in quel caso imposta `username = email`).

In sintesi: **schema del dump + colonna `role` + una riga utente con email,
password bcrypt e role='admin' → il login funziona subito**, sia da client macOS sia
via API.

---

## 3) Compilare l'app Swift su macOS e collegarla al backend

### Requisiti

- macOS 13 o superiore
- **Swift 5.9+** — basta installare le *Xcode Command Line Tools*:
  ```
  xcode-select --install
  ```
  (oppure Xcode completo, che include tutto)

### Build

Dalla cartella `client/InventionsManager`:

```
swift build
.build/debug/InventionsManager
```

oppure apri `Package.swift` con Xcode e premi Run.

> Il framework Swift Charts (usato per gli istogrammi) è incluso nel toolchain:
> nessuna dipendenza esterna da scaricare.

### Collegamento con il backend

- Se backend e client girano sulla **stessa macchina**, non devi fare nulla:
  `APIClient.swift` punta di default a `http://127.0.0.1:8000`.
- Se il backend è su **un'altra macchina della rete**, modifica in
  `client/InventionsManager/Sources/APIClient.swift`:
  ```swift
  static let baseURL = URL(string: "http://INDIRIZZO-DEL-BACKEND:8000")!
  ```
  e rilancia la build. Attenzione: sul backend remoto l'host deve essere raggiungibile
  (ad esempio `php artisan serve --host=0.0.0.0` lato server, e porta 8000 aperta
  nel firewall).

### Prua di funzionamento

1. Avvia il backend (`php artisan serve`).
2. Avvia il client.
3. Login con l'email e la password dell'utente (es. Simone, `role = 'admin'`).
4. Se il login passa, il token viene salvato e tutte le liste/schede/dashboard
   (/api/inventions, /api/patents, /api/stats/..., ecc.) funzionano.

---

## Riepilogo rapido

```
── Computer con il DB/MySQL ────────────────────────────
  copia backend/  →  .env (DB_CONNECTION=mysql, credenziali)
  in MySQL:  ALTER TABLE users ADD COLUMN role ...;  (poi UPDATE role='admin')
  php artisan serve                # 127.0.0.1:8000

── Mac con Swift ────────────────────────────────────────
  xcode-select --install
  cd client/InventionsManager
  swift build && .build/debug/InventionsManager
  # baseURL già 127.0.0.1:8000 se tutto in locale
```