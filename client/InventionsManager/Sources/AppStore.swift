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

    func loadAll() async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            async let inv = client.fetchPage(Invention.self, path: "/api/inventions")
            async let pat = client.fetchPage(Patent.self, path: "/api/patents")
            async let invent = client.fetchPage(Inventor.self, path: "/api/inventors")
            async let structList = client.fetch([Structure].self, path: "/api/structures")
            async let appl = client.fetchPage(Applicant.self, path: "/api/applicants")
            async let cons = client.fetchPage(Consultant.self, path: "/api/consultants")
            async let firmList = client.fetchPage(PatentServiceFirm.self, path: "/api/patent-service-firms")
            async let scad = client.fetchPage(Scadenza.self, path: "/api/scadenze")
            async let stepList = client.fetch([Step].self, path: "/api/steps")
            async let roleList = client.fetch([InventorRole].self, path: "/api/inventor-roles")
            async let procList = client.fetch([PatentProcedure].self, path: "/api/patent-procedures")
            async let dash = client.fetch(Dashboard.self, path: "/api/dashboard")

            inventions = try await inv
            patents = try await pat
            inventors = try await invent
            structures = try await structList
            applicants = try await appl
            consultants = try await cons
            firms = try await firmList
            scadenze = try await scad
            steps = try await stepList
            roles = try await roleList
            procedures = try await procList
            dashboard = try await dash
        } catch {
            self.error = error.localizedDescription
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