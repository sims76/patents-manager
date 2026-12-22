import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case server(String)
    case unauthorized
    case invalidData(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "URL dell'API non valido."
        case .server(let message): return message
        case .unauthorized: return "Sessione scaduta, effettua di nuovo il login."
        case .invalidData(let detail): return "Risposta non valida dal server: \(detail)"
        }
    }
}

/// Client HTTP minimale verso il backend Laravel.
final class APIClient {
    static let shared = APIClient()

    /// Cambia questo valore se il backend non gira in locale sulla porta di default.
    static let baseURL = URL(string: "http://127.0.0.1:8000")!

    private static let tokenKey = "pm_token"

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        session = URLSession(configuration: config)
    }

    var token: String? {
        get { UserDefaults.standard.string(forKey: Self.tokenKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.tokenKey) }
    }

    // MARK: - Auth

    struct User: Codable {
        let id: Int
        let name: String
        let email: String
        let role: String
    }

    struct LoginResult: Codable {
        let token: String
        let user: User
    }

    func login(email: String, password: String) async throws -> LoginResult {
        let data = try await request(path: "/api/login", method: "POST", body: ["email": email, "password": password], authenticated: false)
        let result = try decode(LoginResult.self, from: data)
        token = result.token
        return result
    }

    func me() async throws -> User {
        try await decode(User.self, from: request(path: "/api/me", method: "GET", body: nil, authenticated: true))
    }

    func logout() async {
        defer { token = nil }
        guard token != nil else { return }
        _ = try? await request(path: "/api/logout", method: "POST", body: [:] as [String: String], authenticated: true)
    }

    // MARK: - GET helpers

    func fetch<T: Decodable>(_ type: T.Type, path: String, query: [String: String] = [:]) async throws -> T {
        try await decode(T.self, from: request(path: path, method: "GET", body: nil, query: query, authenticated: true))
    }

    /// Estrae l'array `data` dalle risposte paginate di Laravel.
    func fetchPage<T: Decodable>(_ type: T.Type, path: String, query: [String: String] = [:]) async throws -> [T] {
        let payload = try await request(path: path, method: "GET", body: nil, query: query, authenticated: true)
        guard
            let json = try JSONSerialization.jsonObject(with: payload) as? [String: Any],
            let rows = json["data"] as? [[String: Any]]
        else {
            throw APIError.invalidData("risposta paginata non valida")
        }
        let data = try JSONSerialization.data(withJSONObject: rows)
        return try decode([T].self, from: data)
    }

    // MARK: - Mutations (admin)

    @discardableResult
    func create(path: String, body: [String: Any]) async throws -> Data {
        try await request(path: path, method: "POST", body: body, authenticated: true)
    }

    @discardableResult
    func update(path: String, body: [String: Any]) async throws -> Data {
        try await request(path: path, method: "PUT", body: body, authenticated: true)
    }

    func destroy(path: String) async throws {
        _ = try await request(path: path, method: "DELETE", body: nil, authenticated: true)
    }

    // MARK: - Core request

    private func request(
        path: String,
        method: String,
        body: [String: Any]?,
        query: [String: String] = [:],
        authenticated: Bool = true
    ) async throws -> Data {
        // Separa query string.eventuale dal path: appendingPathComponent codificherebbe il "?".
        var pathWithQuery = path
        var inlineQuery: [String: String] = [:]
        if let qStart = pathWithQuery.firstIndex(of: "?") {
            let pairString = pathWithQuery[pathWithQuery.index(after: qStart)...]
            pathWithQuery = String(pathWithQuery[..<qStart])
            for pair in pairString.split(separator: "&") {
                let kv = pair.split(separator: "=", maxSplits: 1)
                if kv.count == 2 { inlineQuery[String(kv[0])] = String(kv[1]) }
            }
        }

        guard var components = URLComponents(url: Self.baseURL, resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        // baseURL non ha path, ma il trim va fatto prima della concatenazione, non sulla somma.
        let basePath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let trimmedPath = pathWithQuery.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        components.path = "/" + [basePath, trimmedPath].filter { !$0.isEmpty }.joined(separator: "/")
        let allQuery = query.merging(inlineQuery) { new, _ in new }
        if !allQuery.isEmpty {
            components.queryItems = allQuery.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else { throw APIError.invalidURL }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        if authenticated, let token = token {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body {
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
            urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await session.data(for: urlRequest)

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidData("risposta vuota")
        }
        if http.statusCode == 401 {
            token = nil
            throw APIError.unauthorized
        }
        if http.statusCode == 422,
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let errors = json["errors"] as? [String: [String]],
           let firstField = errors.keys.sorted().first,
           let firstMessage = errors[firstField]?.first {
            throw APIError.server("Dati non validi (\(firstField)): \(firstMessage)")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.server(Self.errorMessage(from: data) ?? "Errore dal server (HTTP \(http.statusCode)).")
        }
        return data
    }

    private static func errorMessage(from data: Data) -> String? {
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let message = json["message"] as? String
        else { return nil }
        return message
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw APIError.invalidData(String(describing: error))
        }
    }
}