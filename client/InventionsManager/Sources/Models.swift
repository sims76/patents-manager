import Foundation

// I campi dei modelli Laravel sono serializzati con i nomi esatti delle colonne DB
// (mix di snake_case e camelCase), quindi ogni modello ha CodingKeys esplicite.
// I campi `let` vengono decodati in modo tollerante: la stessaEntità compare sia in
// risposte piene (dettaglio) sia in risposte ridotte (liste, relazioni parziali).

extension KeyedDecodingContainer {
    /// MySQL serializza i boolean come 0/1 (Int): accetta sia Bool che Int.
    func decodeBool(_ key: Key, as type: Bool.Type = Bool.self) throws -> Bool {
        if let b = try? decode(Bool.self, forKey: key) { return b }
        if let i = try? decode(Int.self, forKey: key) { return i != 0 }
        throw DecodingError.typeMismatch(
            Bool.self,
            .init(codingPath: codingPath + [key], debugDescription: "atteso Bool o Int 0/1")
        )
    }
}

// MARK: - Riferimenti leggeri

struct Ref: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
}

struct LiteInvention: Codable, Identifiable, Hashable {
    let id: Int
    let title: String

    enum CodingKeys: String, CodingKey { case id, title }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = (try? c.decode(String.self, forKey: .title)) ?? "Invenzione #\(id)"
    }

    init(id: Int, title: String) { self.id = id; self.title = title }
}

struct LitePatent: Codable, Identifiable, Hashable {
    let id: Int
    let title: String

    enum CodingKeys: String, CodingKey { case id, title }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = (try? c.decode(String.self, forKey: .title)) ?? "Deposito #\(id)"
    }

    init(id: Int, title: String) { self.id = id; self.title = title }
}

private let apiDateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd"
    f.locale = Locale(identifier: "en_US_POSIX")
    return f
}()

// MARK: - Step (fase procedurale)

struct Step: Codable, Identifiable, Hashable {
    let id: Int
    let step: String
    let stepOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, step
        case stepOrder = "step_order"
    }
}

// MARK: - Struttura

struct Structure: Codable, Identifiable, Hashable {
    let id: Int
    let nome: String
    let area: String?

    var displayName: String { nome }
}

// MARK: - Ruolo inventore

struct InventorRole: Codable, Identifiable, Hashable {
    let id: Int
    let roleName: String

    enum CodingKeys: String, CodingKey {
        case id
        case roleName = "role_name"
    }

    var displayName: String { roleName }
}

// MARK: - Procedura di deposito

struct PatentProcedure: Codable, Identifiable, Hashable {
    let id: Int
    let procedureKind: String
    let procedureName: String

    enum CodingKeys: String, CodingKey {
        case id
        case procedureKind = "procedure_kind"
        case procedureName = "procedure_name"
    }

    var displayName: String { procedureName }
}

// MARK: - Inventore

struct Inventor: Codable, Identifiable, Hashable {
    let id: Int
    let nome: String
    let cognome: String
    let genere: String?
    let cf: String?
    let structureId: Int?
    let roleId: String?
    let email: String?
    let telefono: String?
    let cellulare: String?
    let ssd: String?
    let ssdDescription: String?

    let structure: Structure?
    let role: InventorRole?

    enum CodingKeys: String, CodingKey {
        case id, nome, cognome, genere, cf, email, telefono, cellulare, ssd
        case structureId = "structure_id"
        case roleId = "role_id"
        case ssdDescription = "ssd_description"
        case structure, role
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        nome = (try? c.decode(String.self, forKey: .nome)) ?? ""
        cognome = (try? c.decode(String.self, forKey: .cognome)) ?? ""
        genere = try c.decodeIfPresent(String.self, forKey: .genere)
        cf = try c.decodeIfPresent(String.self, forKey: .cf)
        structureId = try c.decodeIfPresent(Int.self, forKey: .structureId)
        roleId = try c.decodeIfPresent(String.self, forKey: .roleId)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        telefono = try c.decodeIfPresent(String.self, forKey: .telefono)
        cellulare = try c.decodeIfPresent(String.self, forKey: .cellulare)
        ssd = try c.decodeIfPresent(String.self, forKey: .ssd)
        ssdDescription = try c.decodeIfPresent(String.self, forKey: .ssdDescription)
        structure = try c.decodeIfPresent(Structure.self, forKey: .structure)
        role = try c.decodeIfPresent(InventorRole.self, forKey: .role)
    }

    var displayName: String { "\(cognome) \(nome)" }
    var isExternal: Bool { structure?.nome.uppercased().contains("EXT") ?? false }
}

// MARK: - Invenzione

struct Invention: Codable, Identifiable, Hashable {
    let id: Int
    let title: String
    let description: String?
    let sector: String?
    let disclosureDate: String?
    let stepId: Int?
    let hasPatents: Bool
    let procedureName: String?
    let toBeCompleted: Bool
    let createdAt: String?

    let step: Step?
    let patents: [Patent]
    let inventors: [Inventor]
    let notes: [Note]
    let files: [FileRef]

    enum CodingKeys: String, CodingKey {
        case id, title, description, sector
        case disclosureDate = "disclosure_date"
        case stepId = "step_id"
        case hasPatents
        case procedureName = "procedure_name"
        case toBeCompleted = "to_be_completed"
        case createdAt = "created_at"
        case step, patents, inventors, notes, files
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = (try? c.decode(String.self, forKey: .title)) ?? "Invenzione #\(id)"
        description = try c.decodeIfPresent(String.self, forKey: .description)
        sector = try c.decodeIfPresent(String.self, forKey: .sector)
        disclosureDate = try c.decodeIfPresent(String.self, forKey: .disclosureDate)
        stepId = try c.decodeIfPresent(Int.self, forKey: .stepId)
        hasPatents = (try? c.decodeBool(.hasPatents)) ?? false
        procedureName = try c.decodeIfPresent(String.self, forKey: .procedureName)
        toBeCompleted = (try? c.decodeBool(.toBeCompleted)) ?? true
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        step = try c.decodeIfPresent(Step.self, forKey: .step)
        patents = (try? c.decodeIfPresent([Patent].self, forKey: .patents)) ?? []
        inventors = (try? c.decodeIfPresent([Inventor].self, forKey: .inventors)) ?? []
        notes = (try? c.decodeIfPresent([Note].self, forKey: .notes)) ?? []
        files = (try? c.decodeIfPresent([FileRef].self, forKey: .files)) ?? []
    }
}

// MARK: - Deposito

struct Patent: Codable, Identifiable, Hashable {
    let id: Int
    let inventionId: Int?
    let tipologiaId: Int?
    let stepId: Int?
    let patentServiceFirmId: Int?
    let title: String
    let filingNumber: String?
    let filingDate: String?
    let grantDate: String?
    let withdrawDate: String?
    let alive: Bool
    let priority: Bool
    let abstract: String?
    let description: String?

    let invention: Invention?
    let tipologia: PatentProcedure?
    let step: Step?
    let firm: PatentServiceFirm?
    let applicants: [Applicant]
    let scadenze: [Scadenza]
    let notes: [Note]

    enum CodingKeys: String, CodingKey {
        case id, title, alive, priority, abstract, description
        case inventionId = "invention_id"
        case tipologiaId = "tipologia_id"
        case stepId = "step_id"
        case patentServiceFirmId = "patent_service_firm_id"
        case filingNumber = "filingNumber"
        case filingDate = "filingDate"
        case grantDate = "grantDate"
        case withdrawDate = "withdrawDate"
        case invention, tipologia, step, firm, applicants, scadenze, notes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        inventionId = try c.decodeIfPresent(Int.self, forKey: .inventionId)
        tipologiaId = try c.decodeIfPresent(Int.self, forKey: .tipologiaId)
        stepId = try c.decodeIfPresent(Int.self, forKey: .stepId)
        patentServiceFirmId = try c.decodeIfPresent(Int.self, forKey: .patentServiceFirmId)
        title = (try? c.decode(String.self, forKey: .title)) ?? "Deposito #\(id)"
        filingNumber = try c.decodeIfPresent(String.self, forKey: .filingNumber)
        filingDate = try c.decodeIfPresent(String.self, forKey: .filingDate)
        grantDate = try c.decodeIfPresent(String.self, forKey: .grantDate)
        withdrawDate = try c.decodeIfPresent(String.self, forKey: .withdrawDate)
        alive = (try? c.decodeBool(.alive)) ?? true
        priority = (try? c.decodeBool(.priority)) ?? false
        abstract = try c.decodeIfPresent(String.self, forKey: .abstract)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        invention = try c.decodeIfPresent(Invention.self, forKey: .invention)
        tipologia = try c.decodeIfPresent(PatentProcedure.self, forKey: .tipologia)
        step = try c.decodeIfPresent(Step.self, forKey: .step)
        firm = try c.decodeIfPresent(PatentServiceFirm.self, forKey: .firm)
        applicants = (try? c.decodeIfPresent([Applicant].self, forKey: .applicants)) ?? []
        scadenze = (try? c.decodeIfPresent([Scadenza].self, forKey: .scadenze)) ?? []
        notes = (try? c.decodeIfPresent([Note].self, forKey: .notes)) ?? []
    }

    var filingDateValue: Date? { filingDate.flatMap(apiDateFormatter.date(from:)) }
    var grantDateValue: Date? { grantDate.flatMap(apiDateFormatter.date(from:)) }
    var withdrawDateValue: Date? { withdrawDate.flatMap(apiDateFormatter.date(from:)) }
}

// MARK: - Titolare / applicant

struct Applicant: Codable, Identifiable, Hashable {
    let id: Int
    let titolare: String
    let indirizzo: String?
    let cap: String?
    let citta: String?
    let email: String?
    let pec: String?
    let telefono: String?
    let pIva: String?
    let tipo: String?

    let patents: [LitePatent]

    enum CodingKeys: String, CodingKey {
        case id, titolare, indirizzo, cap, citta, email, pec, telefono, tipo, patents
        case pIva = "p_iva"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        titolare = (try? c.decode(String.self, forKey: .titolare)) ?? "Titolare #\(id)"
        indirizzo = try c.decodeIfPresent(String.self, forKey: .indirizzo)
        cap = try c.decodeIfPresent(String.self, forKey: .cap)
        citta = try c.decodeIfPresent(String.self, forKey: .citta)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        pec = try c.decodeIfPresent(String.self, forKey: .pec)
        telefono = try c.decodeIfPresent(String.self, forKey: .telefono)
        pIva = try c.decodeIfPresent(String.self, forKey: .pIva)
        tipo = try c.decodeIfPresent(String.self, forKey: .tipo)
        patents = (try? c.decodeIfPresent([LitePatent].self, forKey: .patents)) ?? []
    }

    var displayName: String { titolare }
}

// MARK: - Studio di consulenza brevettale

struct PatentServiceFirm: Codable, Identifiable, Hashable {
    let id: Int
    let ragioneSociale: String
    let indirizzo: String?
    let cap: String?
    let citta: String?
    let settori: String?
    let pIva: String?
    let pec: String?
    let email: String?
    let consultants: [Consultant]

    enum CodingKeys: String, CodingKey {
        case id, indirizzo, cap, citta, settori, pec, email, consultants
        case ragioneSociale = "ragione_sociale"
        case pIva = "p_iva"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        ragioneSociale = (try? c.decode(String.self, forKey: .ragioneSociale)) ?? "Studio #\(id)"
        indirizzo = try c.decodeIfPresent(String.self, forKey: .indirizzo)
        cap = try c.decodeIfPresent(String.self, forKey: .cap)
        citta = try c.decodeIfPresent(String.self, forKey: .citta)
        settori = try c.decodeIfPresent(String.self, forKey: .settori)
        pIva = try c.decodeIfPresent(String.self, forKey: .pIva)
        pec = try c.decodeIfPresent(String.self, forKey: .pec)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        consultants = (try? c.decodeIfPresent([Consultant].self, forKey: .consultants)) ?? []
    }

    var displayName: String { ragioneSociale }
}

// MARK: - Consulente

struct Consultant: Codable, Identifiable, Hashable {
    let id: Int
    let nome: String
    let cognome: String
    let tel: String?
    let email: String?
    let mobile: String?
    let settore: String?
    let patentServiceFirmId: Int?

    let firm: PatentServiceFirm?

    enum CodingKeys: String, CodingKey {
        case id, nome, cognome, tel, email, mobile, settore, firm
        case patentServiceFirmId = "patent_service_firm_id"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        nome = (try? c.decode(String.self, forKey: .nome)) ?? ""
        cognome = (try? c.decode(String.self, forKey: .cognome)) ?? ""
        tel = try c.decodeIfPresent(String.self, forKey: .tel)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        mobile = try c.decodeIfPresent(String.self, forKey: .mobile)
        settore = try c.decodeIfPresent(String.self, forKey: .settore)
        patentServiceFirmId = try c.decodeIfPresent(Int.self, forKey: .patentServiceFirmId)
        firm = try c.decodeIfPresent(PatentServiceFirm.self, forKey: .firm)
    }

    var displayName: String { "\(cognome) \(nome)" }
}

// MARK: - Scadenza

struct Scadenza: Codable, Identifiable, Hashable {
    let id: Int
    let idPatent: Int
    let dataScadenza: String
    let scadenza: String
    let note: String?

    let patent: LitePatent?

    enum CodingKeys: String, CodingKey {
        case id, scadenza, note, patent
        case idPatent = "id_patent"
        case dataScadenza = "data_scadenza"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        idPatent = (try? c.decode(Int.self, forKey: .idPatent)) ?? 0
        dataScadenza = (try? c.decode(String.self, forKey: .dataScadenza)) ?? ""
        scadenza = (try? c.decode(String.self, forKey: .scadenza)) ?? ""
        note = try c.decodeIfPresent(String.self, forKey: .note)
        patent = try c.decodeIfPresent(LitePatent.self, forKey: .patent)
    }

    var dateValue: Date? { apiDateFormatter.date(from: dataScadenza) }
}

// MARK: - Nota

struct Note: Codable, Identifiable, Hashable {
    let id: Int
    let inventionId: Int?
    let patentId: Int?
    let note: String
    let current: Bool
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, note, current
        case inventionId = "invention_id"
        case patentId = "patent_id"
        case createdAt = "created_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        inventionId = try c.decodeIfPresent(Int.self, forKey: .inventionId)
        patentId = try c.decodeIfPresent(Int.self, forKey: .patentId)
        note = (try? c.decode(String.self, forKey: .note)) ?? ""
        current = (try? c.decodeBool(.current)) ?? true
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
    }
}

// MARK: - File

struct FileRef: Codable, Identifiable, Hashable {
    let id: Int
    let path: String
    let description: String?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, path, description
        case createdAt = "created_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        path = (try? c.decode(String.self, forKey: .path)) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description)
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
    }

    var fileName: String { (path as NSString).lastPathComponent }
}

// MARK: - Costo

struct Cost: Codable, Identifiable, Hashable {
    let id: Int
    let importoPreventivato: Double?
    let dataPreventivo: String?
    let importoFatturato: Double?
    let dataFattura: String?
    let numeroFattura: String?
    let importoPagato: Double?
    let dataPagamento: String?
    let causale: String?
    let affidamento: Bool
    let corrente: Bool
    let patentServiceFirmId: Int?
    let patentId: Int?

    let patent: LitePatent?
    let firm: PatentServiceFirm?

    enum CodingKeys: String, CodingKey {
        case id, causale, affidamento, corrente, patent, firm
        case importoPreventivato = "importo_preventivato"
        case dataPreventivo = "data_preventivo"
        case importoFatturato = "importo_fatturato"
        case dataFattura = "data_fattura"
        case numeroFattura = "numero_fattura"
        case importoPagato = "importo_pagato"
        case dataPagamento = "data_pagamento"
        case patentServiceFirmId = "id_patent_service_firm"
        case patentId = "id_patent"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        importoPreventivato = try c.decodeIfPresent(Double.self, forKey: .importoPreventivato)
        dataPreventivo = try c.decodeIfPresent(String.self, forKey: .dataPreventivo)
        importoFatturato = try c.decodeIfPresent(Double.self, forKey: .importoFatturato)
        dataFattura = try c.decodeIfPresent(String.self, forKey: .dataFattura)
        numeroFattura = try c.decodeIfPresent(String.self, forKey: .numeroFattura)
        importoPagato = try c.decodeIfPresent(Double.self, forKey: .importoPagato)
        dataPagamento = try c.decodeIfPresent(String.self, forKey: .dataPagamento)
        causale = try c.decodeIfPresent(String.self, forKey: .causale)
        affidamento = (try? c.decodeBool(.affidamento)) ?? true
        corrente = (try? c.decodeBool(.corrente)) ?? true
        patentServiceFirmId = try c.decodeIfPresent(Int.self, forKey: .patentServiceFirmId)
        patentId = try c.decodeIfPresent(Int.self, forKey: .patentId)
        patent = try c.decodeIfPresent(LitePatent.self, forKey: .patent)
        firm = try c.decodeIfPresent(PatentServiceFirm.self, forKey: .firm)
    }
}

// MARK: - Riga attività (dashboard)

struct ActivityRow: Codable, Identifiable, Hashable {
    let type: String
    let id: Int
    let title: String
    let step: String?
    let daysElapsed: Int
    let referenceDate: String?

    enum CodingKeys: String, CodingKey {
        case type, id, title, step
        case daysElapsed = "days_elapsed"
        case referenceDate = "reference_date"
    }

    var rowID: String { "\(type)-\(id)" }
}

// MARK: - Dashboard

struct Dashboard: Codable, Hashable {
    let upcomingScadenze: [Scadenza]
    let activity: [ActivityRow]

    enum CodingKeys: String, CodingKey {
        case upcomingScadenze = "upcoming_scadenze"
        case activity
    }
}

// MARK: - Connections

struct InventionConnections: Codable, Hashable {
    let inventions: [Invention]
    let patents: [Patent]
}

// MARK: - Formattazione

enum Fmt {
    static func date(_ value: String?) -> String {
        guard let value, let date = apiDateFormatter.date(from: value) else { return "—" }
        let output = DateFormatter()
        output.dateStyle = .medium
        output.timeStyle = .none
        output.locale = Locale(identifier: "it_IT")
        return output.string(from: date)
    }

    static func money(_ value: Double?) -> String {
        guard let value else { return "—" }
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "it_IT")
        return f.string(from: NSNumber(value: value)) ?? String(format: "€ %.2f", value)
    }
}