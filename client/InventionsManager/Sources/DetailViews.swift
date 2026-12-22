import SwiftUI
import Charts

// MARK: - Dashboard

/// Utility condivisa dai grafici a barre: estende il dominio X oltre le categorie
/// ai bordi (scala lineare invece che categorica), così le barre risultano larghe
/// quasi quanto la categoria e sono facili da colpire al click.
func chartDomain(_ labels: [String]) -> ClosedRange<Double> {
    guard !labels.isEmpty else { return -1...1 }
    let indices = Array(0...labels.count - 1).map(Double.init)
    return ClosedRange(uncheckedBounds: (indices.first! - 1.5, indices.last! + 1.5))
}

struct DashboardView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    StatTile(title: "Invenzioni", value: "\(store.inventions.count)", icon: "lightbulb.fill", color: Theme.orange)
                    StatTile(title: "Depositi", value: "\(store.patents.count)", icon: "doc.text.magnifyingglass", color: Theme.accent)
                    StatTile(title: "Depositi attivi", value: "\(store.patents.filter(\.alive).count)", icon: "checkmark.seal.fill", color: Theme.green)
                    StatTile(title: "Inventori", value: "\(store.inventors.count)", icon: "person.2.fill", color: Theme.accent)
                }

                SectionHeader(title: "Scadenze nei prossimi due mesi", systemImage: "calendar.badge.clock")
                if let scadenze = store.dashboard?.upcomingScadenze, !scadenze.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(scadenze) { scadenza in
                            HStack(spacing: 12) {
                                let days = Calendar.current.dateComponents([.day], from: Date(), to: scadenza.dateValue ?? Date()).day ?? 0
                                Badge(text: days < 0 ? "Scaduta" : "\(days) giorni", color: days < 0 ? Theme.red : (days <= 15 ? Theme.red : (days <= 45 ? Theme.orange : Theme.green)))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(scadenza.scadenza).font(.system(size: 13, weight: .semibold))
                                    EntityLink(target: .patent(scadenza.idPatent), title: scadenza.patent?.title ?? "Deposito #\(scadenza.idPatent)", icon: "doc.text")
                                }
                                Spacer()
                                Text(Fmt.date(scadenza.dataScadenza)).font(.system(size: 12)).foregroundStyle(Theme.gray)
                            }
                            .pmCard()
                        }
                    }
                } else {
                    Text("Nessuna scadenza nei prossimi due mesi.").foregroundStyle(Theme.gray).pmCard()
                }

                SectionHeader(title: "Attività per tempo trascorso", systemImage: "clock")
                if let activity = store.dashboard?.activity, !activity.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(activity) { row in
                            HStack(spacing: 12) {
                                Image(systemName: row.type == "invention" ? "lightbulb" : "doc.text")
                                    .foregroundStyle(row.type == "invention" ? Theme.orange : Theme.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    if row.type == "invention" {
                                        EntityLink(target: .invention(row.id), title: row.title, icon: nil)
                                    } else {
                                        EntityLink(target: .patent(row.id), title: row.title, icon: nil)
                                    }
                                    if let step = row.step { Text("Fase: \(step)").font(.system(size: 11)).foregroundStyle(Theme.gray) }
                                }
                                Spacer()
                                Text("\(row.daysElapsed) giorni")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(row.daysElapsed > 90 ? Theme.red : (row.daysElapsed > 30 ? Theme.orange : Theme.green))
                            }
                            .pmCard()
                        }
                    }
                } else {
                    Text("Nessuna attività da segnalare.").foregroundStyle(Theme.gray).pmCard()
                }
            }
            .padding()
        }
        .task { await store.loadDashboard() }
    }
}

// MARK: - Statistiche depositi

/// Statistiche depositi: cumulativo a data selezionata, istogrammi per stato
/// (anno, settore, nazionale/internazionale, struttura) con click su ogni barra
/// che apre la tabella dei depositi conteggiati. Dati da /api/stats/patents e
/// /api/stats/patents/detail.
struct StatsView: View {
    @EnvironmentObject var store: AppStore

    struct PatentStat: Decodable {
        struct Cumulativo: Decodable {
            let depositi: Int?
            let concessi: Int?
            let abbandonati: Int?
            let attivi: Int?
            let pending: Int?
            let portafoglio: Int?
        }
        struct StatusCounts: Decodable {
            let granted: Int?
            let pending: Int?
            let inactive: Int?
        }
        let cumulativo: Cumulativo?
        let byYear: [String: StatusCounts]?
        let byStructure: [String: StatusCounts]?
        let bySector: [String: StatusCounts]?
        let byScope: [String: StatusCounts]?
        let asOf: String?

        private enum CodingKeys: String, CodingKey {
            case cumulativo
            case byYear = "by_year"
            case byStructure = "by_structure"
            case bySector = "by_sector"
            case byScope = "by_scope"
            case asOf = "as_of"
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            cumulativo = try? c.decode(Cumulativo.self, forKey: .cumulativo)
            // Un array PHP vuoto arriva come [] e va trattato come dizionario vuoto.
            byYear = try? Self.statusMap(c, .byYear)
            byStructure = try? Self.statusMap(c, .byStructure)
            bySector = try? Self.statusMap(c, .bySector)
            byScope = try? Self.statusMap(c, .byScope)
            asOf = try? c.decode(String.self, forKey: .asOf)
        }

        private static func statusMap(_ c: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) throws -> [String: StatusCounts]? {
            if let dict = try? c.decode([String: StatusCounts].self, forKey: key) { return dict }
            _ = try? c.decode([String].self, forKey: key) // array vuoto -> mappa vuota
            return [:]
        }
    }

    /// Riga di un istogramma per stato.
    private struct StatusRow: Identifiable {
        let label: String
        let granted: Int
        let pending: Int
        let inactive: Int
        var id: String { label }
        var total: Int { granted + pending + inactive }
    }

    /// Riga del dettaglio (click su una barra).
    struct DetailPatent: Decodable, Identifiable, Hashable {
        let id: Int
        let title: String
        let filingDate: String?
        let grantDate: String?
        let withdrawDate: String?
        let alive: Bool
        let status: String
        let scope: String?
        let sector: String?
    }

    private struct DetailResponse: Decodable {
        let patents: [DetailPatent]
    }

    @State private var stats: PatentStat?
    @State private var errorText: String?

    // Form portfolio a data selezionata
    @State private var portfolioDate: Date = Date()
    @State private var portfolioTotals: PatentStat.Cumulativo?
    @State private var portfolioLoading = false

    // Dettaglio al click su una barra
    @State private var detailTitleItem: DetailTitleItem?
    @State private var detailRows: [DetailPatent] = []
    @State private var detailLoading = false

    private static let isoDate: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private var yearRows: [StatusRow] {
        (stats?.byYear ?? [:])
            .sorted { $0.key < $1.key }
            .map { StatusRow(label: $0.key, granted: $0.value.granted ?? 0, pending: $0.value.pending ?? 0, inactive: $0.value.inactive ?? 0) }
    }

    private var scopeRows: [StatusRow] {
        (stats?.byScope ?? [:])
            .sorted { $0.key < $1.key }
            .map { StatusRow(label: $0.key, granted: $0.value.granted ?? 0, pending: $0.value.pending ?? 0, inactive: $0.value.inactive ?? 0) }
    }

    private var sectorRows: [StatusRow] {
        (stats?.bySector ?? [:])
            .sorted { $0.key < $1.key }
            .map { StatusRow(label: $0.key, granted: $0.value.granted ?? 0, pending: $0.value.pending ?? 0, inactive: $0.value.inactive ?? 0) }
    }

    private var structureRows: [StatusRow] {
        (stats?.byStructure ?? [:])
            .sorted { $0.key < $1.key }
            .map { StatusRow(label: $0.key, granted: $0.value.granted ?? 0, pending: $0.value.pending ?? 0, inactive: $0.value.inactive ?? 0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let totals = stats?.cumulativo {
                    HStack(spacing: 12) {
                        StatTile(title: "Depositi cumulativi", value: "\(totals.depositi ?? 0)", icon: "doc.text.magnifyingglass", color: Theme.accent)
                        StatTile(title: "Concessi", value: "\(totals.concessi ?? 0)", icon: "checkmark.seal.fill", color: Theme.green)
                        StatTile(title: "In attesa", value: "\(totals.pending ?? 0)", icon: "hourglass", color: Theme.orange)
                        StatTile(title: "Abbandonati", value: "\(totals.abbandonati ?? 0)", icon: "archivebox", color: Theme.gray)
                    }
                    HStack(spacing: 12) {
                        StatTile(title: "In portafoglio", value: "\(totals.portafoglio ?? 0)", icon: "folder.fill", color: Theme.accent)
                        StatTile(title: "Attivi alla data", value: "\(totals.attivi ?? 0)", icon: "checkmark.seal", color: Theme.green)
                    }
                }

                portfolioSection

                if !yearRows.isEmpty {
                    SectionHeader(title: "Depositi per anno", systemImage: "calendar")
                    stackedChart(yearRows, dimension: "year")
                    LegendRow()
                }

                if !scopeRows.isEmpty {
                    SectionHeader(title: "Nazionali e internazionali", systemImage: "globe.europe.africa")
                    stackedChart(scopeRows, dimension: "scope")
                    LegendRow()
                }

                if !sectorRows.isEmpty {
                    SectionHeader(title: "Depositi per settore", systemImage: "tag")
                    stackedChart(sectorRows, dimension: "sector")
                    LegendRow()
                }

                if !structureRows.isEmpty {
                    SectionHeader(title: "Depositi per struttura", systemImage: "building.columns")
                    stackedChart(structureRows, dimension: "structure")
                    LegendRow()
                }

                if let errorText {
                    Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.red)
                }
            }
            .padding()
        }
        .task { await loadStats() }
        .sheet(item: $detailTitleItem) { item in
            PatentDetailSheet(title: item.title, rows: detailRows, loading: detailLoading) {
                detailTitleItem = nil
            }
        }
    }

    // MARK: Portfolio a data

    private var portfolioSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Portfolio a data selezionata", systemImage: "calendar.badge.clock")
            HStack(spacing: 10) {
                DatePicker(
                    "Data",
                    selection: $portfolioDate,
                    in: Date.distantPast...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .onChange(of: portfolioDate) { _ in
                    Task { await loadPortfolio() }
                }
                Button {
                    Task { await loadPortfolio() }
                } label: {
                    if portfolioLoading {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Calcola", systemImage: "play.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(portfolioLoading)
            }
            if let totals = portfolioTotals {
                VStack(spacing: 6) {
                    PortfolioRow(label: "Depositi totali", value: totals.depositi ?? 0, color: Theme.accent)
                    PortfolioRow(label: "Concessi", value: totals.concessi ?? 0, color: Theme.green)
                    PortfolioRow(label: "Abbandonati", value: totals.abbandonati ?? 0, color: Theme.gray)
                    PortfolioRow(label: "Ancora in vita", value: totals.attivi ?? 0, color: Theme.orange)
                }
            }
        }
        .pmCard()
    }

    private func loadPortfolio() async {
        portfolioLoading = true
        defer { portfolioLoading = false }
        let iso = Self.isoDate.string(from: portfolioDate)
        do {
            let result = try await APIClient.shared.fetch(
                PatentStat.self,
                path: "/api/stats/patents?as_of=\(iso)"
            )
            portfolioTotals = result.cumulativo
        } catch {
            errorText = error.localizedDescription
        }
    }

    // MARK: Grafici

    @ViewBuilder
    private func stackedChart(_ rows: [StatusRow], dimension: String) -> some View {
        Chart {
            ForEach(rows) { row in
                BarMark(x: .value("Gruppo", row.label), y: .value("Concessi", row.granted))
                    .foregroundStyle(Theme.green)
                BarMark(x: .value("Gruppo", row.label), y: .value("In attesa", row.pending))
                    .foregroundStyle(Theme.accent)
                BarMark(x: .value("Gruppo", row.label), y: .value("Inattivi", row.inactive))
                    .foregroundStyle(Theme.gray)
            }
        }
        .chartXScale(domain: chartDomain(rows.map(\.label)))
        .chartXAxis {
            AxisMarks(values: rows.map { $0.label }) { value in
                AxisGridLine()
                AxisValueLabel()
            }
        }
        .chartLegend(.hidden)
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onTapGesture { location in
                        // Il plot occupa tutto il chart: il frame locale e' l'area di disegno.
                        let frame = geo.frame(in: .local)
                        let x = location.x - frame.origin.x
                        guard let label: String = proxy.value(atX: x) else { return }
                        Task { await loadDetail(dimension: dimension, value: label) }
                    }
            }
        }
        .frame(height: 240)
        .pmCard()
    }

    private struct LegendRow: View {
        var body: some View {
            HStack(spacing: 16) {
                LegendDot(color: Theme.green, label: "Concessi")
                LegendDot(color: Theme.accent, label: "In attesa")
                LegendDot(color: Theme.gray, label: "Inattivi")
                Spacer()
                Text("Clicca su una barra per il dettaglio").font(.system(size: 11)).foregroundStyle(Theme.gray)
            }
        }
    }

    private struct LegendDot: View {
        let color: Color
        let label: String
        var body: some View {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(label).font(.system(size: 11))
            }
        }
    }

    private struct PortfolioRow: View {
        let label: String
        let value: Int
        let color: Color

        var body: some View {
            HStack {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(label).font(.system(size: 12))
                Spacer()
                Text("\(value)").font(.system(size: 14, weight: .bold))
            }
        }
    }

    // MARK: Dettaglio al click

    private struct DetailTitleItem: Identifiable {
        let id = UUID()
        let title: String
    }

    private func loadDetail(dimension: String, value: String) async {
        detailTitleItem = DetailTitleItem(title: "\(value)")
        detailRows = []
        detailLoading = true
        defer { detailLoading = false }
        let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
        do {
            let result = try await APIClient.shared.fetch(
                DetailResponse.self,
                path: "/api/stats/patents/detail?dimension=\(dimension)&value=\(encoded)"
            )
            detailRows = result.patents
        } catch {
            errorText = error.localizedDescription
            detailTitleItem = nil
        }
    }

    private func loadStats() async {
        do {
            stats = try await APIClient.shared.fetch(PatentStat.self, path: "/api/stats/patents")
        } catch is CancellationError {
            // Cambio sezione durante il caricamento: nessun errore da mostrare.
        } catch {
            errorText = error.localizedDescription
        }
    }
}

/// Tabella dei depositi conteggiati in un gruppo di statistica.
private struct PatentDetailSheet: View {
    let title: String
    let rows: [StatsView.DetailPatent]
    let loading: Bool
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Dettaglio: \(title)").font(.system(size: 15, weight: .bold))
                Spacer()
                Button(action: onClose) { Image(systemName: "xmark.circle.fill").font(.system(size: 16)) }
                    .buttonStyle(.plain)
            }
            if loading {
                ProgressView("Caricamento…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if rows.isEmpty {
                EmptyPlaceholder(text: "Nessun deposito in questo gruppo.")
            } else {
                Table(rows) {
                    TableColumn("Deposito") { row in
                        HStack(spacing: 6) {
                            Image(systemName: "doc.text").foregroundStyle(Theme.accent)
                            Text(row.title)
                        }
                    }
                    .width(min: 180)
                    TableColumn("Settore") { row in Text(row.sector ?? "—") }
                    TableColumn("Deposito il") { row in Text(Fmt.date(row.filingDate)) }
                    TableColumn("Naz./Int.") { row in Text(row.scope ?? "—") }
                    TableColumn("Stato") { row in
                        let color: Color = row.status == "granted" ? Theme.green : (row.status == "pending" ? Theme.accent : Theme.gray)
                        let label: String = row.status == "granted" ? "Concesso" : (row.status == "pending" ? "In attesa" : "Inattivo")
                        Badge(text: label, color: color)
                    }
                }
                .frame(minWidth: 560, minHeight: 320)
            }
        }
        .padding()
        .frame(minWidth: 620, minHeight: 400)
    }
}

// MARK: - Statistiche inventori

/// Dashboard inventori: istogrammi bicolore M/F per anno, struttura, settore e
/// ruolo; click su una barra/colore per la tabella degli inventori conteggiati.
/// Dati da /api/stats/inventors e /api/stats/inventors/detail.
struct InventorStatsView: View {
    @EnvironmentObject var store: AppStore

    struct InventorStat: Decodable {
        struct GroupCounts: Decodable {
            let m: Int?
            let f: Int?
            var percentF: Double?

            private enum CodingKeys: String, CodingKey {
                case m = "M"
                case f = "F"
                case percentF = "percent_f"
            }

            init(from decoder: Decoder) throws {
                let c = try decoder.container(keyedBy: CodingKeys.self)
                m = try? c.decode(Int.self, forKey: .m)
                f = try? c.decode(Int.self, forKey: .f)
                percentF = try? c.decode(Double.self, forKey: .percentF)
            }
        }
        let byYear: [String: GroupCounts]?
        let byStructure: [String: GroupCounts]?
        let bySector: [String: GroupCounts]?
        let byRole: [String: GroupCounts]?

        private enum CodingKeys: String, CodingKey {
            case byYear = "by_year"
            case byStructure = "by_structure"
            case bySector = "by_sector"
            case byRole = "by_role"
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            // Un array PHP vuoto arriva come [] e va trattato come dizionario vuoto.
            byYear = try? Self.groupMap(c, .byYear)
            byStructure = try? Self.groupMap(c, .byStructure)
            bySector = try? Self.groupMap(c, .bySector)
            byRole = try? Self.groupMap(c, .byRole)
        }

        private static func groupMap(_ c: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) throws -> [String: GroupCounts]? {
            if let dict = try? c.decode([String: GroupCounts].self, forKey: key) { return dict }
            _ = try? c.decode([String].self, forKey: key) // array vuoto -> mappa vuota
            return [:]
        }
    }

    private struct GenderRow: Identifiable {
        let label: String
        let male: Int
        let female: Int
        var id: String { label }
    }

    struct DetailInventor: Decodable, Identifiable, Hashable {
        let id: Int
        let nome: String
        let cognome: String
        let structure: String?
        let role: String?
    }

    private struct DetailResponse: Decodable {
        let inventors: [DetailInventor]
    }

    @State private var stats: InventorStat?
    @State private var errorText: String?

    @State private var detailTitleItem: DetailTitleItem?
    @State private var detailRows: [DetailInventor] = []
    @State private var detailLoading = false

    private var yearRows: [GenderRow] {
        (stats?.byYear ?? [:])
            .sorted { $0.key < $1.key }
            .map { GenderRow(label: $0.key, male: $0.value.m ?? 0, female: $0.value.f ?? 0) }
    }

    private var structureRows: [GenderRow] {
        (stats?.byStructure ?? [:])
            .sorted { $0.key < $1.key }
            .map { GenderRow(label: $0.key, male: $0.value.m ?? 0, female: $0.value.f ?? 0) }
    }

    private var sectorRows: [GenderRow] {
        (stats?.bySector ?? [:])
            .sorted { $0.key < $1.key }
            .map { GenderRow(label: $0.key, male: $0.value.m ?? 0, female: $0.value.f ?? 0) }
    }

    private var roleRows: [GenderRow] {
        (stats?.byRole ?? [:])
            .sorted { $0.key < $1.key }
            .map { GenderRow(label: $0.key, male: $0.value.m ?? 0, female: $0.value.f ?? 0) }
    }

    static let maleColor = Color(red: 0.23, green: 0.51, blue: 0.96)
    static let femaleColor = Color(red: 0.91, green: 0.35, blue: 0.60)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !yearRows.isEmpty {
                    SectionHeader(title: "Inventori per anno (primo deposito prioritario)", systemImage: "calendar")
                    genderChart(yearRows, dimension: "year")
                    GenderLegend()
                }

                if !structureRows.isEmpty {
                    SectionHeader(title: "Inventori per struttura", systemImage: "building.columns")
                    genderChart(structureRows, dimension: "structure")
                    GenderLegend()
                }

                if !sectorRows.isEmpty {
                    SectionHeader(title: "Inventori per settore", systemImage: "tag")
                    genderChart(sectorRows, dimension: "sector")
                    GenderLegend()
                }

                if !roleRows.isEmpty {
                    SectionHeader(title: "Inventori per ruolo", systemImage: "person.badge.shield.checkmark")
                    genderChart(roleRows, dimension: "role")
                    GenderLegend()
                }

                if let errorText {
                    Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.red)
                }
            }
            .padding()
        }
        .task { await loadStats() }
        .sheet(item: $detailTitleItem) { item in
            InventorDetailSheet(title: item.title, rows: detailRows, loading: detailLoading) {
                detailTitleItem = nil
            }
        }
    }

    @ViewBuilder
    private func genderChart(_ rows: [GenderRow], dimension: String) -> some View {
        Chart {
            ForEach(rows) { row in
                BarMark(x: .value("Gruppo", row.label), y: .value("Uomini", row.male))
                    .foregroundStyle(InventorStatsView.maleColor)
                BarMark(x: .value("Gruppo", row.label), y: .value("Donne", row.female))
                    .foregroundStyle(InventorStatsView.femaleColor)
            }
        }
        .chartXScale(domain: chartDomain(rows.map(\.label)))
        .chartXAxis {
            AxisMarks(values: rows.map { $0.label }) { value in
                AxisGridLine()
                AxisValueLabel()
            }
        }
        .chartLegend(.hidden)
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onTapGesture { location in
                        // Il plot occupa tutto il chart: il frame locale e' l'area di disegno.
                        let frame = geo.frame(in: .local)
                        let x = location.x - frame.origin.x
                        guard let label: String = proxy.value(atX: x) else { return }
                        Task { await loadDetail(dimension: dimension, value: label) }
                    }
            }
        }
        .frame(height: 240)
        .pmCard()
    }

    private struct GenderLegend: View {
        var body: some View {
            HStack(spacing: 16) {
                HStack(spacing: 5) {
                    Circle().fill(InventorStatsView.maleColor).frame(width: 8, height: 8)
                    Text("Maschi").font(.system(size: 11))
                }
                HStack(spacing: 5) {
                    Circle().fill(InventorStatsView.femaleColor).frame(width: 8, height: 8)
                    Text("Femmine").font(.system(size: 11))
                }
                Spacer()
                Text("Clicca su una barra per il dettaglio").font(.system(size: 11)).foregroundStyle(Theme.gray)
            }
        }
    }

    private struct DetailTitleItem: Identifiable {
        let id = UUID()
        let title: String
    }

    private func loadDetail(dimension: String, value: String) async {
        detailTitleItem = DetailTitleItem(title: "\(value)")
        detailRows = []
        detailLoading = true
        defer { detailLoading = false }
        let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
        do {
            let result = try await APIClient.shared.fetch(
                DetailResponse.self,
                path: "/api/stats/inventors/detail?dimension=\(dimension)&value=\(encoded)"
            )
            detailRows = result.inventors
        } catch {
            errorText = error.localizedDescription
            detailTitleItem = nil
        }
    }

    private func loadStats() async {
        do {
            stats = try await APIClient.shared.fetch(InventorStat.self, path: "/api/stats/inventors")
        } catch is CancellationError {
            // Cambio sezione durante il caricamento: nessun errore da mostrare.
        } catch {
            errorText = error.localizedDescription
        }
    }
}

/// Tabella degli inventori conteggiati in un gruppo di statistica.
private struct InventorDetailSheet: View {
    let title: String
    let rows: [InventorStatsView.DetailInventor]
    let loading: Bool
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Dettaglio: \(title)").font(.system(size: 15, weight: .bold))
                Spacer()
                Button(action: onClose) { Image(systemName: "xmark.circle.fill").font(.system(size: 16)) }
                    .buttonStyle(.plain)
            }
            if loading {
                ProgressView("Caricamento…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if rows.isEmpty {
                EmptyPlaceholder(text: "Nessun inventore in questo gruppo.")
            } else {
                Table(rows) {
                    TableColumn("Inventore") { row in
                        HStack(spacing: 6) {
                            Image(systemName: "person.fill").foregroundStyle(Theme.accent)
                            Text("\(row.cognome) \(row.nome)")
                        }
                    }
                    .width(min: 160)
                    TableColumn("Struttura") { row in Text(row.structure ?? "—") }
                    TableColumn("Ruolo") { row in Text(row.role ?? "—") }
                }
                .frame(minWidth: 480, minHeight: 320)
            }
        }
        .padding()
        .frame(minWidth: 540, minHeight: 400)
    }
}

// MARK: - Schede di dettaglio

struct DetailContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView { content.padding() }
    }
}

struct InventionDetailView: View {
    let id: Int
    @EnvironmentObject var store: AppStore
    @State private var invention: Invention?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let invention {
                DetailContainer {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(invention.title).font(.system(size: 22, weight: .bold))
                                Spacer()
                            }
                            HStack(spacing: 6) {
                                if let sector = invention.sector { Badge(text: sector) }
                                if let step = invention.step { Badge(text: step.step, color: Theme.green) }
                                if invention.hasPatents { Badge(text: "Depositata", color: Theme.accent) }
                            }
                        }

                        if let description = invention.description {
                            Text(description).font(.system(size: 13)).pmCard()
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            DetailRow(label: "Data divulgazione", value: Fmt.date(invention.disclosureDate))
                            if let procedureName = invention.procedureName {
                                DetailRow(label: "Procedura indicata", value: procedureName)
                            }
                            DetailRow(label: "Creata il", value: Fmt.date(invention.createdAt))
                        }
                        .pmCard()

                        SectionHeader(title: "Inventori", systemImage: "person.2", count: invention.inventors.count)
                        ForEach(invention.inventors) { inventor in
                            EntityLink(target: .inventor(inventor.id), title: inventor.displayName, icon: "person.circle.fill")
                                .pmCard()
                        }
                        if invention.inventors.isEmpty { Text("Nessun inventore associato.").foregroundStyle(Theme.gray) }

                        SectionHeader(title: "Depositi", systemImage: "doc.text.magnifyingglass", count: invention.patents.count)
                        ForEach(invention.patents) { patent in
                            EntityLink(target: .patent(patent.id), title: patent.title, icon: "doc.text.fill")
                                .pmCard()
                        }
                        if invention.patents.isEmpty { Text("Nessun deposito associato.").foregroundStyle(Theme.gray) }

                        if !invention.notes.isEmpty {
                            SectionHeader(title: "Note", systemImage: "note.text", count: invention.notes.count)
                            ForEach(invention.notes) { note in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(note.note).font(.system(size: 13))
                                    Text(Fmt.date(note.createdAt)).font(.system(size: 11)).foregroundStyle(Theme.gray)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .pmCard()
                            }
                        }

                        if !invention.files.isEmpty {
                            SectionHeader(title: "File", systemImage: "paperclip", count: invention.files.count)
                            ForEach(invention.files) { file in
                                HStack(spacing: 8) {
                                    Image(systemName: "paperclip").foregroundStyle(Theme.accent)
                                    Text(file.fileName).font(.system(size: 13))
                                    Spacer()
                                    if let description = file.description {
                                        Text(description).font(.system(size: 11)).foregroundStyle(Theme.gray)
                                    }
                                }
                                .pmCard()
                            }
                        }
                    }
                }
            } else if let errorText {
                EmptyPlaceholder(text: errorText)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(invention?.title ?? "Invenzione")
        .task {
            do { invention = try await store.invention(id: id) }
            catch { errorText = error.localizedDescription }
        }
    }
}

struct PatentDetailView: View {
    let id: Int
    @EnvironmentObject var store: AppStore
    @State private var patent: Patent?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let patent {
                DetailContainer {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(patent.title).font(.system(size: 22, weight: .bold))
                                Spacer()
                            }
                            HStack(spacing: 6) {
                                if let tipologia = patent.tipologia { Badge(text: tipologia.procedureName) }
                                if patent.priority { Badge(text: "Priorità", color: Theme.red) }
                                if let step = patent.step { Badge(text: step.step, color: Theme.green) }
                                Badge(text: patent.alive ? "Attivo" : "Inattivo", color: patent.alive ? Theme.green : Theme.gray)
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            if let invention = patent.invention {
                                DetailRow(label: "Invenzione", value: invention.title)
                            }
                            DetailRow(label: "Numero deposito", value: patent.filingNumber ?? "—")
                            DetailRow(label: "Data deposito", value: Fmt.date(patent.filingDate))
                            DetailRow(label: "Data concessione", value: Fmt.date(patent.grantDate))
                            DetailRow(label: "Data ritiro", value: Fmt.date(patent.withdrawDate))
                        }
                        .pmCard()

                        if let abstract = patent.abstract, !abstract.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Abstract").font(.system(size: 13, weight: .semibold))
                                Text(abstract).font(.system(size: 13))
                            }
                            .pmCard()
                        }

                        SectionHeader(title: "Invenzione", systemImage: "lightbulb")
                        if let invention = patent.invention {
                            EntityLink(target: .invention(invention.id), title: invention.title, icon: "lightbulb.fill")
                                .pmCard()
                        } else {
                            Text("Nessuna invenzione associata.").foregroundStyle(Theme.gray)
                        }

                        SectionHeader(title: "Titolari", systemImage: "building.2", count: patent.applicants.count)
                        ForEach(patent.applicants) { applicant in
                            EntityLink(target: .applicant(applicant.id), title: applicant.titolare, icon: "building.2.fill")
                                .pmCard()
                        }
                        if patent.applicants.isEmpty { Text("Nessun titolare associato.").foregroundStyle(Theme.gray) }

                        if let firm = patent.firm {
                            SectionHeader(title: "Studio", systemImage: "briefcase")
                            EntityLink(target: .firm(firm.id), title: firm.ragioneSociale, icon: "briefcase.fill")
                                .pmCard()
                        }

                        SectionHeader(title: "Scadenze", systemImage: "calendar", count: patent.scadenze.count)
                        ForEach(patent.scadenze) { scadenza in
                            HStack {
                                Badge(text: scadenza.scadenza)
                                Spacer()
                                Text(Fmt.date(scadenza.dataScadenza)).font(.system(size: 12)).foregroundStyle(Theme.gray)
                            }
                            .pmCard()
                        }
                        if patent.scadenze.isEmpty { Text("Nessuna scadenza registrata.").foregroundStyle(Theme.gray) }

                        if !patent.notes.isEmpty {
                            SectionHeader(title: "Note", systemImage: "note.text", count: patent.notes.count)
                            ForEach(patent.notes) { note in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(note.note).font(.system(size: 13))
                                    Text(Fmt.date(note.createdAt)).font(.system(size: 11)).foregroundStyle(Theme.gray)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .pmCard()
                            }
                        }
                    }
                }
            } else if let errorText {
                EmptyPlaceholder(text: errorText)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(patent?.title ?? "Deposito")
        .task {
            do { patent = try await store.patent(id: id) }
            catch { errorText = error.localizedDescription }
        }
    }
}

struct InventorDetailView: View {
    let id: Int
    @EnvironmentObject var store: AppStore
    @State private var inventor: Inventor?
    @State private var connections: InventionConnections?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let inventor {
                DetailContainer {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(inventor.isExternal ? Theme.orange : Theme.accent)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(inventor.displayName).font(.system(size: 22, weight: .bold))
                                HStack(spacing: 6) {
                                    if let role = inventor.role { Badge(text: role.roleName, color: Theme.green) }
                                    if inventor.isExternal { Badge(text: "Esterno", color: Theme.orange) }
                                }
                            }
                            Spacer()
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            if let structure = inventor.structure {
                                DetailRow(label: "Struttura", value: structure.nome)
                            }
                            if let ssd = inventor.ssd { DetailRow(label: "SSD", value: ssd) }
                            if let ssdDescription = inventor.ssdDescription { DetailRow(label: "Descrizione SSD", value: ssdDescription) }
                            if let email = inventor.email { DetailRow(label: "Email", value: email) }
                            if let telefono = inventor.telefono { DetailRow(label: "Telefono", value: telefono) }
                            if let cellulare = inventor.cellulare { DetailRow(label: "Cellulare", value: cellulare) }
                        }
                        .pmCard()

                        if let structure = inventor.structure {
                            SectionHeader(title: "Struttura di riferimento", systemImage: "building.columns")
                            EntityLink(target: .structure(structure.id), title: structure.nome, icon: "building.columns.fill")
                                .pmCard()
                        }

                        SectionHeader(title: "Invenzioni", systemImage: "lightbulb", count: connections?.inventions.count ?? 0)
                        ForEach(connections?.inventions ?? []) { invention in
                            EntityLink(target: .invention(invention.id), title: invention.title, icon: "lightbulb.fill")
                                .pmCard()
                        }
                        if connections != nil && connections?.inventions.isEmpty == true {
                            Text("Nessuna invenzione collegata.").foregroundStyle(Theme.gray)
                        }

                        SectionHeader(title: "Depositi", systemImage: "doc.text.magnifyingglass", count: connections?.patents.count ?? 0)
                        ForEach(connections?.patents ?? []) { patent in
                            EntityLink(target: .patent(patent.id), title: patent.title, icon: "doc.text.fill")
                                .pmCard()
                        }
                        if connections != nil && connections?.patents.isEmpty == true {
                            Text("Nessun deposito collegato.").foregroundStyle(Theme.gray)
                        }
                    }
                }
            } else if let errorText {
                EmptyPlaceholder(text: errorText)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(inventor?.displayName ?? "Inventore")
        .task {
            do {
                inventor = try await APIClient.shared.fetch(Inventor.self, path: "/api/inventors/\(id)")
                connections = try await store.inventorConnections(id: id)
            } catch { errorText = error.localizedDescription }
        }
    }
}

struct StructureDetailView: View {
    let id: Int
    @EnvironmentObject var store: AppStore
    @State private var structure: Structure?
    @State private var connections: InventionConnections?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let structure {
                DetailContainer {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(Theme.accent)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(structure.nome).font(.system(size: 22, weight: .bold))
                                if let area = structure.area { Badge(text: area) }
                            }
                            Spacer()
                        }

                        SectionHeader(title: "Inventori afferenti", systemImage: "person.2")
                        let afferenti = store.inventors.filter { $0.structureId == structure.id }
                        ForEach(afferenti) { inventor in
                            EntityLink(target: .inventor(inventor.id), title: inventor.displayName, icon: "person.circle.fill")
                                .pmCard()
                        }
                        if afferenti.isEmpty { Text("Nessun inventore afferente.").foregroundStyle(Theme.gray) }

                        SectionHeader(title: "Invenzioni collegate", systemImage: "lightbulb", count: connections?.inventions.count ?? 0)
                        ForEach(connections?.inventions ?? []) { invention in
                            EntityLink(target: .invention(invention.id), title: invention.title, icon: "lightbulb.fill")
                                .pmCard()
                        }
                        if connections != nil && connections?.inventions.isEmpty == true {
                            Text("Nessuna invenzione collegata.").foregroundStyle(Theme.gray)
                        }

                        SectionHeader(title: "Depositi collegati", systemImage: "doc.text.magnifyingglass", count: connections?.patents.count ?? 0)
                        ForEach(connections?.patents ?? []) { patent in
                            EntityLink(target: .patent(patent.id), title: patent.title, icon: "doc.text.fill")
                                .pmCard()
                        }
                        if connections != nil && connections?.patents.isEmpty == true {
                            Text("Nessun deposito collegato.").foregroundStyle(Theme.gray)
                        }
                    }
                }
            } else if let errorText {
                EmptyPlaceholder(text: errorText)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(structure?.nome ?? "Struttura")
        .task {
            do {
                let cached = store.structures.first { $0.id == id }
                if let cached {
                    structure = cached
                } else {
                    let list = try await APIClient.shared.fetch([Structure].self, path: "/api/structures")
                    structure = list.first { $0.id == id }
                }
                connections = try await store.structureConnections(id: id)
            } catch { errorText = error.localizedDescription }
        }
    }
}

struct ApplicantDetailView: View {
    let id: Int
    @EnvironmentObject var store: AppStore
    @State private var applicant: Applicant?
    @State private var connections: InventionConnections?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let applicant {
                DetailContainer {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "building.2.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(Theme.accent)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(applicant.titolare).font(.system(size: 22, weight: .bold))
                                if let tipo = applicant.tipo { Badge(text: tipo, color: Theme.green) }
                            }
                            Spacer()
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            if let indirizzo = applicant.indirizzo { DetailRow(label: "Indirizzo", value: indirizzo) }
                            if let cap = applicant.cap, let citta = applicant.citta {
                                DetailRow(label: "Città", value: "\(cap) \(citta)")
                            }
                            if let email = applicant.email { DetailRow(label: "Email", value: email) }
                            if let pec = applicant.pec { DetailRow(label: "PEC", value: pec) }
                            if let telefono = applicant.telefono { DetailRow(label: "Telefono", value: telefono) }
                            if let pIva = applicant.pIva { DetailRow(label: "P.IVA", value: pIva) }
                        }
                        .pmCard()

                        SectionHeader(title: "Invenzioni", systemImage: "lightbulb", count: connections?.inventions.count ?? 0)
                        ForEach(connections?.inventions ?? []) { invention in
                            EntityLink(target: .invention(invention.id), title: invention.title, icon: "lightbulb.fill")
                                .pmCard()
                        }
                        if connections != nil && connections?.inventions.isEmpty == true {
                            Text("Nessuna invenzione collegata.").foregroundStyle(Theme.gray)
                        }

                        SectionHeader(title: "Depositi", systemImage: "doc.text.magnifyingglass", count: connections?.patents.count ?? 0)
                        ForEach(connections?.patents ?? []) { patent in
                            EntityLink(target: .patent(patent.id), title: patent.title, icon: "doc.text.fill")
                                .pmCard()
                        }
                        if connections != nil && connections?.patents.isEmpty == true {
                            Text("Nessun deposito collegato.").foregroundStyle(Theme.gray)
                        }
                    }
                }
            } else if let errorText {
                EmptyPlaceholder(text: errorText)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(applicant?.titolare ?? "Titolare")
        .task {
            do {
                let cachedApplicant = store.applicants.first { $0.id == id }
                if let cachedApplicant {
                    applicant = cachedApplicant
                } else {
                    applicant = try await APIClient.shared.fetch(Applicant.self, path: "/api/applicants/\(id)")
                }
                connections = try await store.applicantConnections(id: id)
            } catch { errorText = error.localizedDescription }
        }
    }
}

struct FirmDetailView: View {
    let id: Int
    @EnvironmentObject var store: AppStore
    @State private var firm: PatentServiceFirm?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let firm {
                DetailContainer {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "briefcase.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(Theme.accent)
                            Text(firm.ragioneSociale).font(.system(size: 22, weight: .bold))
                            Spacer()
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            if let indirizzo = firm.indirizzo { DetailRow(label: "Indirizzo", value: indirizzo) }
                            if let cap = firm.cap, let citta = firm.citta {
                                DetailRow(label: "Città", value: "\(cap) \(citta)")
                            }
                            if let settori = firm.settori { DetailRow(label: "Settori", value: settori) }
                            if let email = firm.email { DetailRow(label: "Email", value: email) }
                            if let pec = firm.pec { DetailRow(label: "PEC", value: pec) }
                            if let pIva = firm.pIva { DetailRow(label: "P.IVA", value: pIva) }
                        }
                        .pmCard()

                        let consulting = store.consultants.filter { $0.patentServiceFirmId == firm.id }
                        SectionHeader(title: "Consulenti", systemImage: "person.crop.rectangle.stack", count: consulting.count)
                        ForEach(consulting) { consultant in
                            HStack {
                                Text(consultant.displayName).font(.system(size: 13, weight: .semibold))
                                Spacer()
                                if let email = consultant.email {
                                    Text(email).font(.system(size: 11)).foregroundStyle(Theme.gray)
                                }
                            }
                            .pmCard()
                        }
                        if consulting.isEmpty { Text("Nessun consulente associato.").foregroundStyle(Theme.gray) }
                    }
                }
            } else if let errorText {
                EmptyPlaceholder(text: errorText)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(firm?.ragioneSociale ?? "Studio")
        .task {
            do {
                let cachedFirm = store.firms.first { $0.id == id }
                if let cachedFirm {
                    firm = cachedFirm
                } else {
                    firm = try await APIClient.shared.fetch(PatentServiceFirm.self, path: "/api/patent-service-firms/\(id)")
                }
            } catch { errorText = error.localizedDescription }
        }
    }
}