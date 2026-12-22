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
        // Un secondo caricamento concurrente annullerebbe il primo (Task cancellation).
        guard force || !isBooting else { return }
        // Con force si aspetta il caricamento in corso per non sovrapporre richieste.
        if force { while isBooting { try? await Task.sleep(nanoseconds: 50_000_000) } }
        isBooting = true
        isLoading = true
        error = nil
        defer { isLoading = false; isBooting = false }
        await loadList(\.inventions, Invention.self, path: "/api/inventions")
        await loadList(\.patents, Patent.self, path: "/api/patents")
        await loadList(\.inventors, Inventor.self, path: "/api/inventors")
        await loadList(\.structures, Structure.self, path: "/api/structures")
        await loadList(\.applicants, Applicant.self, path: "/api/applicants")
        await loadList(\.consultants, Consultant.self, path: "/api/consultants")
        await loadList(\.firms, PatentServiceFirm.self, path: "/api/patent-service-firms")
        await loadList(\.scadenze, Scadenza.self, path: "/api/scadenze")
        await loadList(\.steps, Step.self, path: "/api/steps")
        await loadList(\.roles, InventorRole.self, path: "/api/inventor-roles")
        await loadList(\.procedures, PatentProcedure.self, path: "/api/patent-procedures")
        do { dashboard = try await client.fetch(Dashboard.self, path: "/api/dashboard") }
        catch { self.error = "Dashboard: \(error.localizedDescription)" }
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
        } catch {
            if (error as? CancellationError) != nil {
                // Richiesta annullata (es. cambio sezione durante il caricamento): si ritenta dopo.
                return
            }
            // Un array che non si decodifica puo' essere una risposta paginata: riprova.
            do { self[keyPath: keyPath] = try await client.fetchPage(T.self, path: path) }
            catch { self.error = "\(path): \(error.localizedDescription)" }
        }
            // Richiesta annullata (es. cambio sezione durante il caricamento): si ritenta dopo.
            self.error = nil
        }
    }

    func loadDashboard() async {
        do { dashboard = try await client.fetch(Dashboard.self, path: "/api/dashboard") }
        catch { self.error = error.localizedDescription }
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