import Foundation

/// Store centrale: mantiene lo stato di sessione e le liste/caricamenti asincroni.
@MainActor
final class AppStore: ObservableObject {
    // Sessione
    @Published var currentUser: APIClient.User?
    @Published var sessionExpired = false
    @Published var isLoading = false
    @Published var error: String?

    // Liste principali
    @Published var inventions: [Invention] = []
    @Published var patents: [Patent] = []
    @Published var inventors: [Inventor] = []
    @Published var structures: [Structure] = []
    @Published var applicants: [Applicant] = []
    @Published var consultants: [Consultant] = []
    @Published var firms: [PatentServiceFirm] = []
    @Published var scadenze: [Scadenza] = []

    // Liste di riferimento
    @Published var steps: [Step] = []
    @Published var roles: [InventorRole] = []
    @Published var procedures: [PatentProcedure] = []

    // Dashboard
    @Published var dashboard: Dashboard?

    // Cache connessioni caricate in dettaglio
    @Published var inventorConnections: [Int: InventionConnections] = [:]
    @Published var structureConnections: [Int: InventionConnections] = [:]
    @Published var applicantConnections: [Int: InventionConnections] = [:]

    var isAdmin: Bool { currentUser?.role == "admin" }

    private let client = APIClient.shared

    /// Evita caricamenti concorrenti ripetuti (una vista che appare e scompare
    /// durante l'avvio puo' annullare il caricamento in corso).
    private var isBooting = false

    init() {
        if client.token != nil {
            Task { await restoreSession() }
        }
    }

    // MARK: - Sessione

    func login(email: String, password: String) async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let result = try await client.login(email: email, password: password)
            currentUser = result.user
            sessionExpired = false
            await loadAll()
        } catch is CancellationError {
            // Login annullato dall'utente: nessun errore da mostrare.
        } catch {
            self.error = error.localizedDescription
        }
    }

    func restoreSession() async {
        do {
            currentUser = try await client.me()
            sessionExpired = false
            await loadAll()
        } catch is APIError {
            client.token = nil
            currentUser = nil
            sessionExpired = true
        } catch is CancellationError {
            // Avvio annullato (finestra chiusa subito dopo): si ritenta al prossimo avvio.
        } catch {
            self.error = error.localizedDescription
        }
    }

    func logout() async {
        await client.logout()
        currentUser = nil
        clearData()
    }

    private func clearData() {
        inventions = []; patents = []; inventors = []
        structures = []; applicants = []; consultants = []
        firms = []; scadenze = []; steps = []; roles = []
        procedures = []; dashboard = nil
        inventorConnections = [:]; structureConnections = [:]; applicantConnections = [:]
    }

    // MARK: - Caricamento

    /// Carica ogni lista in autonomia: un endpoint che fallisce non blocca le altre,
    /// così una sezione vuota è accompagnata dal proprio messaggio d'errore.
    func loadAll(force: Bool = false) async {
        // Le richieste viaggiano in Task detached: la cancellazione del chiamante
        // (cambio sezione) non le ferma piu'. I caricamenti concorrenti sono
        // idempotenti, quindi si può rilanciare liberamente; isBooting resta solo
        // per esporre isLoading.
        isBooting = true
        isLoading = true
        error = nil
        defer { isLoading = false; isBooting = false }

        // Ogni lista viene caricata nel proprio Task "detached": se la vista che
        // ha avviato il caricamento scompare (cambio sezione), la cancellazione
        // non colpisce il caricamento in corso — prima una sola richiesta
        // annullata fermava tutto, lasciando le liste vuote con errore "cancelled".
        // I detached Task ereditano il MainActor (classe @MainActor) e vivono
        // oltre la cancellazione del chiamante.
        startList(\.inventions, Invention.self, path: "/api/inventions")
        startList(\.patents, Patent.self, path: "/api/patents")
        startList(\.inventors, Inventor.self, path: "/api/inventors")
        startList(\.structures, Structure.self, path: "/api/structures")
        startList(\.applicants, Applicant.self, path: "/api/applicants")
        startList(\.consultants, Consultant.self, path: "/api/consultants")
        startList(\.firms, PatentServiceFirm.self, path: "/api/patent-service-firms")
        startList(\.scadenze, Scadenza.self, path: "/api/scadenze")
        startList(\.steps, Step.self, path: "/api/steps")
        startList(\.roles, InventorRole.self, path: "/api/inventor-roles")
        startList(\.procedures, PatentProcedure.self, path: "/api/patent-procedures")
        Task.detached {
            do { self.dashboard = try await self.client.fetch(Dashboard.self, path: "/api/dashboard") }
            catch { self.recordError("Dashboard: \(error.localizedDescription)") }
        }
    }

    /// Avvia il caricamento di una lista in un Task indipendente dal chiamante.
    private func startList<T: Decodable>(
        _ keyPath: ReferenceWritableKeyPath<AppStore, [T]>,
        _ type: T.Type,
        path: String
    ) {
        Task.detached {
            await self.loadList(keyPath, type, path: path)
        }
    }

    /// Registra un errore nel solo caso che non ci sia gia' un errore visibile
    /// e che non si tratti di una cancellazione (vista cambiata durante il caricamento).
    private func recordError(_ message: String) {
        if error == nil { error = message }
    }

    /// fetch per array semplice, con fallback su fetchPage (risposte paginate).
    private func loadList<T: Decodable>(
        _ keyPath: ReferenceWritableKeyPath<AppStore, [T]>,
        _ type: T.Type,
        path: String
    ) async {
        do {
            let items = try await client.fetch([T].self, path: path)
            self[keyPath: keyPath] = items
        } catch is CancellationError {
            // Richiesta annullata (es. cambio sezione durante il caricamento): si ritenta dopo.
            return
        } catch {
            // Un array che non si decodifica puo' essere una risposta paginata: riprova.
            do { self[keyPath: keyPath] = try await client.fetchPage(T.self, path: path) }
            catch is CancellationError { return }
            catch { self.error = "\(path): \(error.localizedDescription)" }
        }
        // Nota: nessun await qui — i Task detached completano in autonomia e
        // aggiornano le liste quando arrivano; isLoading e' solo indicativo.
        }
    }

    func loadDashboard() async {
        do { dashboard = try await client.fetch(Dashboard.self, path: "/api/dashboard") }
        catch { recordError(error.localizedDescription) }
    }

    // MARK: - Dettaglio (usato dalle schede)

    func invention(id: Int) async throws -> Invention {
        try await client.fetch(Invention.self, path: "/api/inventions/\(id)")
    }

    func patent(id: Int) async throws -> Patent {
        try await client.fetch(Patent.self, path: "/api/patents/\(id)")
    }

    func inventorConnections(id: Int) async throws -> InventionConnections {
        if let cached = inventorConnections[id] { return cached }
        let result = try await client.fetch(InventionConnections.self, path: "/api/inventors/\(id)/connections")
        inventorConnections[id] = result
        return result
    }

    func structureConnections(id: Int) async throws -> InventionConnections {
        if let cached = structureConnections[id] { return cached }
        let result = try await client.fetch(InventionConnections.self, path: "/api/structures/\(id)/inventions")
        structureConnections[id] = result
        return result
    }

    func applicantConnections(id: Int) async throws -> InventionConnections {
        if let cached = applicantConnections[id] { return cached }
        let result = try await client.fetch(InventionConnections.self, path: "/api/applicants/\(id)/connections")
        applicantConnections[id] = result
        return result
    }

    // MARK: - CRUD (admin only, il backend applica il middleware)

    func create(_ path: String, body: [String: Any]) async throws {
        try await client.create(path: path, body: body)
        await loadAll()
    }

    func update(_ path: String, body: [String: Any]) async throws {
        try await client.update(path: path, body: body)
        await loadAll()
    }

    func destroy(_ path: String) async throws {
        try await client.destroy(path: path)
        await loadAll()
    }

    func handleAPIError(_ error: Error) {
        if case APIError.unauthorized = error {
            sessionExpired = true
        } else {
            self.error = error.localizedDescription
        }
    }
}