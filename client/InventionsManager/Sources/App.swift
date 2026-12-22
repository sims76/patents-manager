import SwiftUI

@main
struct InventionsManagerApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup("Gestione Brevetti") {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 1100, minHeight: 700)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Group {
            if store.currentUser == nil {
                LoginView()
            } else {
                MainView()
            }
        }
    }
}

// MARK: - Login

struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ZStack {
            Theme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Theme.headerGradient)
                            .frame(width: 76, height: 76)
                        Image(systemName: "lightbulb.max.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(.white)
                    }

                    Text("Gestione Brevetti")
                        .font(.system(size: 26, weight: .bold))
                    Text("Invenzioni, depositi e scadenze dell'ateneo")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.gray)
                }

                VStack(spacing: 12) {
                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 320)

                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 320)
                        .onSubmit(submit)

                    if store.isLoading {
                        ProgressView().controlSize(.small)
                    }

                    if let error = store.error {
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.red)
                            .multilineTextAlignment(.center)
                            .frame(width: 320)
                    }

                    Button(action: submit) {
                        Text("Accedi")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .controlSize(.large)
                    .frame(width: 320)
                    .disabled(email.isEmpty || password.isEmpty || store.isLoading)
                }
                .padding(28)
                .background(RoundedRectangle(cornerRadius: 18).fill(Color(.controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.gray.opacity(0.15)))
                .shadow(color: Color.black.opacity(0.08), radius: 14, y: 4)
                .padding(.top, 24)

                Spacer()
            }
        }
    }

    private func submit() {
        guard !email.isEmpty, !password.isEmpty else { return }
        Task { await store.login(email: email, password: password) }
    }
}

// MARK: - Navigazione

enum Route: Hashable {
    case dashboard
    case inventions
    case patents
    case inventors
    case structures
    case applicants
    case firms
    case consultants
    case scadenze
    case stats
    case inventorStats

    // Schede di dettaglio
    case inventionDetail(Int)
    case patentDetail(Int)
    case inventorDetail(Int)
    case structureDetail(Int)
    case applicantDetail(Int)
    case firmDetail(Int)
    case consultantDetail(Int)

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .inventions: return "Invenzioni"
        case .patents: return "Depositi"
        case .inventors: return "Inventori"
        case .structures: return "Strutture"
        case .applicants: return "Titolari"
        case .firms: return "Studi"
        case .consultants: return "Consulenti"
        case .scadenze: return "Scadenze"
        case .stats: return "Statistiche depositi"
        case .inventorStats: return "Statistiche inventori"
        default: return "Dettaglio"
        }
    }
}

struct MainView: View {
    @EnvironmentObject var store: AppStore
    @State private var route: Route? = .dashboard

    var body: some View {
        NavigationSplitView {
            SidebarView(route: $route)
        } detail: {
            NavigationStack {
                Group {
                    switch route ?? .dashboard {
                    case .dashboard: DashboardView()
                    case .inventions: InventionsListView()
                    case .patents: PatentsListView()
                    case .inventors: InventorsListView()
                    case .structures: StructuresListView()
                    case .applicants: ApplicantsListView()
                    case .firms: FirmsListView()
                    case .consultants: ConsultantsListView()
                    case .scadenze: ScadenzeListView()
                    case .stats: StatsView()
                    case .inventorStats: InventorStatsView()
                    default: Text("")
                    }
                }
                .navigationDestination(for: EntityLink.Target.self) { target in
                    switch target {
                    case .invention(let id): InventionDetailView(id: id)
                    case .patent(let id): PatentDetailView(id: id)
                    case .inventor(let id): InventorDetailView(id: id)
                    case .structure(let id): StructureDetailView(id: id)
                    case .applicant(let id): ApplicantDetailView(id: id)
                    case .firm(let id): FirmDetailView(id: id)
                    }
                }
                .navigationTitle((route ?? .dashboard).title)
                .task {
                    // Caricamento iniziale agganciato alla navigazione principale (stabile):
                    // i .task delle singole viste verrebbero cancellati al cambio sezione,
                    // lasciando le liste vuote con errore "canceled".
                    if store.inventions.isEmpty || store.patents.isEmpty || store.inventors.isEmpty {
                        await store.loadAll()
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: { Task { await store.logout() } }) {
                            Label("Esci", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    }
                }
            }
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject var store: AppStore
    @Binding var route: Route?

    var body: some View {
        List(selection: $route) {
            Section("Panoramica") {
                Label("Dashboard", systemImage: "square.grid.2x2").tag(Route.dashboard)
                Label("Statistiche depositi", systemImage: "chart.bar.xaxis").tag(Route.stats)
                Label("Statistiche inventori", systemImage: "person.2.wave.2").tag(Route.inventorStats)
                Label("Scadenze", systemImage: "calendar.badge.clock").tag(Route.scadenze)
            }
            Section("Proprietà intellettuale") {
                Label("Invenzioni", systemImage: "lightbulb").tag(Route.inventions)
                Label("Depositi", systemImage: "doc.text.magnifyingglass").tag(Route.patents)
            }
            Section("Anagrafiche") {
                Label("Inventori", systemImage: "person.2").tag(Route.inventors)
                Label("Strutture", systemImage: "building.columns").tag(Route.structures)
                Label("Titolari", systemImage: "building.2").tag(Route.applicants)
                Label("Studi", systemImage: "briefcase").tag(Route.firms)
                Label("Consulenti", systemImage: "person.crop.rectangle.stack").tag(Route.consultants)
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                if let user = store.currentUser {
                    Text(user.name).font(.system(size: 12, weight: .semibold))
                    Text(user.role == "admin" ? "Amministratore" : "Consultazione")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.gray)
                }
            }
            .padding(12)
        }
    }
}