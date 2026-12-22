import SwiftUI

// MARK: - Elenco invenzioni

struct InventionsListView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var showCreate = false
    @State private var loaded = false

    private var filtered: [Invention] {
        store.inventions.filter { $0.title.localizedCaseInsensitiveContains(search) || ($0.sector ?? "").localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            if !loaded {
                ProgressView("Caricamento…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                VStack(spacing: 10) {
                    EmptyPlaceholder(text: store.error == nil ? "Nessuna invenzione presente" : "Nessuna invenzione caricata")
                    if let error = store.error {
                        Text(error).font(.system(size: 12)).foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center).frame(maxWidth: 480)
                    }
                }
            } else {
                List(filtered) { invention in
                    NavigationLink(value: EntityLink.Target.invention(invention.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: "lightbulb.fill").foregroundStyle(Theme.orange)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(invention.title).font(.system(size: 13, weight: .semibold))
                                HStack(spacing: 6) {
                                    if let sector = invention.sector { Badge(text: sector) }
                                    if let step = invention.step { Badge(text: step.step, color: Theme.green) }
                                    if invention.hasPatents { Badge(text: "Depositata", color: Theme.accent) }
                                    else { Badge(text: "Senza deposito", color: Theme.orange) }
                                }
                            }
                            Spacer()
                            Text(Fmt.date(invention.disclosureDate))
                                .font(.system(size: 11)).foregroundStyle(Theme.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
            }
        }
        .sheet(isPresented: $showCreate) { InventionFormView() }
        .task {
            if store.inventions.isEmpty { await store.loadAll(force: true) }
            loaded = true
        }
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.gray)
            TextField("Cerca per titolo o settore…", text: $search).textFieldStyle(.roundedBorder)
            Spacer()
            Button { Task { await store.loadAll(force: true) } } label: { Image(systemName: "arrow.clockwise") }
                .help("Aggiorna")
            if store.isAdmin {
                Button { showCreate = true } label: { Label("Nuova invenzione", systemImage: "plus") }
                    .buttonStyle(.borderedProminent).tint(Theme.accent)
            }
        }
        .padding(.horizontal).padding(.vertical, 10)
    }
}

// MARK: - Elenco depositi

struct PatentsListView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var showCreate = false
    @State private var loaded = false

    private var filtered: [Patent] {
        store.patents.filter { $0.title.localizedCaseInsensitiveContains(search) || ($0.filingNumber ?? "").localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.gray)
                TextField("Cerca per titolo o numero di deposito…", text: $search).textFieldStyle(.roundedBorder)
                Spacer()
                Button { Task { await store.loadAll(force: true) } } label: { Image(systemName: "arrow.clockwise") }
                if store.isAdmin {
                    Button { showCreate = true } label: { Label("Nuovo deposito", systemImage: "plus") }
                        .buttonStyle(.borderedProminent).tint(Theme.accent)
                }
            }
            .padding(.horizontal).padding(.vertical, 10)

            if !loaded {
                ProgressView("Caricamento…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                VStack(spacing: 10) {
                    EmptyPlaceholder(text: store.error == nil ? "Nessun deposito presente" : "Nessun deposito caricato")
                    if let error = store.error {
                        Text(error).font(.system(size: 12)).foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center).frame(maxWidth: 480)
                    }
                }
            } else {
                List(filtered) { patent in
                    NavigationLink(value: EntityLink.Target.patent(patent.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: patent.alive ? "doc.text.fill" : "doc.text")
                                .foregroundStyle(patent.alive ? Theme.accent : Theme.gray)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(patent.title).font(.system(size: 13, weight: .semibold))
                                HStack(spacing: 6) {
                                    if let tipologia = patent.tipologia { Badge(text: tipologia.procedureName) }
                                    if patent.priority { Badge(text: "Priorità", color: Theme.red) }
                                    if let step = patent.step { Badge(text: step.step, color: Theme.green) }
                                    if !patent.alive { Badge(text: "Inattivo", color: Theme.gray) }
                                }
                            }
                            Spacer()
                            Text(Fmt.date(patent.filingDate))
                                .font(.system(size: 11)).foregroundStyle(Theme.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
            }
        }
        .sheet(isPresented: $showCreate) { PatentFormView() }
        .task {
            if store.patents.isEmpty { await store.loadAll(force: true) }
            loaded = true
        }
    }
}

// MARK: - Elenco inventori

struct InventorsListView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var loaded = false

    private var filtered: [Inventor] {
        store.inventors.filter {
            $0.displayName.localizedCaseInsensitiveContains(search)
                || ($0.structure?.nome ?? "").localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.gray)
                TextField("Cerca per nome, cognome o struttura…", text: $search).textFieldStyle(.roundedBorder)
                Spacer()
                Button { Task { await store.loadAll(force: true) } } label: { Image(systemName: "arrow.clockwise") }
            }
            .padding(.horizontal).padding(.vertical, 10)

            if !loaded {
                ProgressView("Caricamento…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                VStack(spacing: 10) {
                    EmptyPlaceholder(text: store.error == nil ? "Nessun inventore presente" : "Nessun inventore caricato")
                    if let error = store.error {
                        Text(error).font(.system(size: 12)).foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center).frame(maxWidth: 480)
                    }
                }
            } else {
                List(filtered) { inventor in
                    NavigationLink(value: EntityLink.Target.inventor(inventor.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(inventor.isExternal ? Theme.orange : Theme.accent)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(inventor.displayName).font(.system(size: 13, weight: .semibold))
                                HStack(spacing: 6) {
                                    if let structure = inventor.structure { Badge(text: structure.nome) }
                                    if let role = inventor.role { Badge(text: role.roleName, color: Theme.green) }
                                    if inventor.isExternal { Badge(text: "Esterno", color: Theme.orange) }
                                }
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
            }
        }
        .task {
            if store.inventors.isEmpty { await store.loadAll(force: true) }
            loaded = true
        }
    }
}

// MARK: - Elenco strutture

struct StructuresListView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        List(store.structures) { structure in
            NavigationLink(value: EntityLink.Target.structure(structure.id)) {
                HStack(spacing: 12) {
                    Image(systemName: "building.columns.fill").foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(structure.nome).font(.system(size: 13, weight: .semibold))
                        if let area = structure.area { Badge(text: area) }
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.inset)
    }
}

// MARK: - Elenco titolari

struct ApplicantsListView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var loaded = false

    private var filtered: [Applicant] {
        store.applicants.filter { $0.titolare.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.gray)
                TextField("Cerca titolare…", text: $search).textFieldStyle(.roundedBorder)
                Spacer()
                Button { Task { await store.loadAll(force: true) } } label: { Image(systemName: "arrow.clockwise") }
            }
            .padding(.horizontal).padding(.vertical, 10)

            if !loaded {
                ProgressView("Caricamento…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                VStack(spacing: 10) {
                    EmptyPlaceholder(text: store.error == nil ? "Nessun titolare presente" : "Nessun titolare caricato")
                    if let error = store.error {
                        Text(error).font(.system(size: 12)).foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center).frame(maxWidth: 480)
                    }
                }
            } else {
                List(filtered) { applicant in
                    NavigationLink(value: EntityLink.Target.applicant(applicant.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: "building.2.fill").foregroundStyle(Theme.accent)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(applicant.titolare).font(.system(size: 13, weight: .semibold))
                                if let tipo = applicant.tipo { Badge(text: tipo, color: Theme.green) }
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
            }
        }
        .task {
            if store.applicants.isEmpty { await store.loadAll(force: true) }
            loaded = true
        }
    }
}

// MARK: - Elenco studi

struct FirmsListView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var loaded = false

    private var filtered: [PatentServiceFirm] {
        store.firms.filter { $0.ragioneSociale.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.gray)
                TextField("Cerca studio…", text: $search).textFieldStyle(.roundedBorder)
                Spacer()
                Button { Task { await store.loadAll(force: true) } } label: { Image(systemName: "arrow.clockwise") }
            }
            .padding(.horizontal).padding(.vertical, 10)

            if !loaded {
                ProgressView("Caricamento…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                VStack(spacing: 10) {
                    EmptyPlaceholder(text: store.error == nil ? "Nessuno studio presente" : "Nessuno studio caricato")
                    if let error = store.error {
                        Text(error).font(.system(size: 12)).foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center).frame(maxWidth: 480)
                    }
                }
            } else {
                List(filtered) { firm in
                    NavigationLink(value: EntityLink.Target.firm(firm.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: "briefcase.fill").foregroundStyle(Theme.accent)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(firm.ragioneSociale).font(.system(size: 13, weight: .semibold))
                                if let citta = firm.citta { Badge(text: citta) }
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
            }
        }
        .task {
            if store.firms.isEmpty { await store.loadAll(force: true) }
            loaded = true
        }
    }
}

// MARK: - Elenco consulenti

struct ConsultantsListView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var loaded = false

    private var filtered: [Consultant] {
        store.consultants.filter { $0.displayName.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.gray)
                TextField("Cerca consulente…", text: $search).textFieldStyle(.roundedBorder)
                Spacer()
                Button { Task { await store.loadAll(force: true) } } label: { Image(systemName: "arrow.clockwise") }
            }
            .padding(.horizontal).padding(.vertical, 10)

            if !loaded {
                ProgressView("Caricamento…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                VStack(spacing: 10) {
                    EmptyPlaceholder(text: store.error == nil ? "Nessun consulente presente" : "Nessun consulente caricato")
                    if let error = store.error {
                        Text(error).font(.system(size: 12)).foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center).frame(maxWidth: 480)
                    }
                }
            } else {
                List(filtered) { consultant in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(consultant.displayName).font(.system(size: 13, weight: .semibold))
                        if let firm = consultant.firm {
                            Text("Studio: \(firm.ragioneSociale)")
                                .font(.system(size: 11)).foregroundStyle(Theme.gray)
                        }
                    }
                    .padding(.vertical, 3)
                }
                .listStyle(.inset)
            }
        }
        .task {
            if store.consultants.isEmpty { await store.loadAll(force: true) }
            loaded = true
        }
    }
}

// MARK: - Elenco scadenze

struct ScadenzeListView: View {
    @EnvironmentObject var store: AppStore

    private var sorted: [Scadenza] {
        store.scadenze.sorted { ($0.dateValue ?? .distantPast) < ($1.dateValue ?? .distantPast) }
    }

    var body: some View {
        Group {
            if sorted.isEmpty {
                EmptyPlaceholder(text: "Nessuna scadenza")
            } else {
                List(sorted) { scadenza in
                    HStack(spacing: 12) {
                        Image(systemName: "calendar.badge.clock").foregroundStyle(daysColor(Scadenza.scadenzaDays(scadenza)))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(scadenza.scadenza).font(.system(size: 13, weight: .semibold))
                            Text("Deposito: \(scadenza.patent?.title ?? "#\(scadenza.idPatent)")")
                                .font(.system(size: 11)).foregroundStyle(Theme.gray)
                        }
                        Spacer()
                        Text(Fmt.date(scadenza.dataScadenza))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(daysColor(Scadenza.scadenzaDays(scadenza)))
                    }
                    .padding(.vertical, 3)
                }
                .listStyle(.inset)
            }
        }
        .task {
            if store.scadenze.isEmpty { await store.loadAll(force: true) }
        }
    }

    private func daysColor(_ days: Int?) -> Color {
        guard let days else { return Theme.gray }
        if days < 0 { return Theme.gray }
        if days <= 15 { return Theme.red }
        if days <= 45 { return Theme.orange }
        return Theme.green
    }
}

extension Scadenza {
    static func scadenzaDays(_ scadenza: Scadenza) -> Int? {
        guard let date = scadenza.dateValue else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: date).day
    }
}