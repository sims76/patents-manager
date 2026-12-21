import SwiftUI

// MARK: - Form nuova invenzione (admin)

struct InventionFormView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var sector = ""
    @State private var disclosureDate = Date()
    @State private var stepID: Int?
    @State private var procedureName = ""
    @State private var saving = false
    @State private var errorText: String?

    private var inputFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nuova invenzione").font(.system(size: 18, weight: .bold))

            TextField("Titolo", text: $title).textFieldStyle(.roundedBorder)
            Editor("Descrizione (min 15 caratteri)", text: $description).frame(height: 90)
            TextField("Settore", text: $sector).textFieldStyle(.roundedBorder)

            HStack {
                DatePicker("Data divulgazione", selection: $disclosureDate, displayedComponents: .date)
                Picker("Fase", selection: $stepID) {
                    Text("—").tag(nil as Int?)
                    ForEach(store.steps) { step in Text(step.step).tag(step.id as Int?) }
                }
                .frame(width: 180)
            }

            TextField("Procedura indicata", text: $procedureName).textFieldStyle(.roundedBorder)

            if let errorText {
                Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.red)
            }

            HStack {
                Spacer()
                Button("Annulla") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Salva") { save() }
                    .buttonStyle(.borderedProminent).tint(Theme.accent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.count < 5 || description.count < 15 || saving)
            }
        }
        .padding(24)
        .frame(width: 520)
    }

    private func save() {
        saving = true
        var body: [String: Any] = [
            "title": title,
            "description": description,
            "disclosure_date": inputFormatter.string(from: disclosureDate),
        ]
        if !sector.isEmpty { body["sector"] = sector }
        if let stepID { body["step_id"] = stepID }
        if !procedureName.isEmpty { body["procedure_name"] = procedureName }

        Task {
            do {
                try await store.create("/api/inventions", body: body)
                dismiss()
            } catch {
                errorText = error.localizedDescription
            }
            saving = false
        }
    }
}

// MARK: - Form nuovo deposito (admin)

struct PatentFormView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var inventionID: Int?
    @State private var tipologiaID: Int?
    @State private var stepID: Int?
    @State private var firmID: Int?
    @State private var filingNumber = ""
    @State private var filingDate = Date()
    @State private var priority = false
    @State private var alive = true
    @State private var abstract = ""
    @State private var saving = false
    @State private var errorText: String?

    private var inputFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nuovo deposito").font(.system(size: 18, weight: .bold))

            TextField("Titolo", text: $title).textFieldStyle(.roundedBorder)

            Picker("Invenzione collegata", selection: $inventionID) {
                Text("—").tag(nil as Int?)
                ForEach(store.inventions) { invention in Text(invention.title).tag(invention.id as Int?) }
            }

            Picker("Studio", selection: $firmID) {
                Text("—").tag(nil as Int?)
                ForEach(store.firms) { firm in Text(firm.ragioneSociale).tag(firm.id as Int?) }
            }

            TextField("Numero deposito", text: $filingNumber).textFieldStyle(.roundedBorder)

            HStack {
                Text("Data deposito")
                DatePicker("", selection: $filingDate, displayedComponents: .date)
                    .labelsHidden()
            }

            Toggle("Deposito di priorità", isOn: $priority)
            Toggle("Attivo", isOn: $alive)

            Editor("Abstract", text: $abstract).frame(height: 70)

            if let errorText {
                Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.red)
            }

            HStack {
                Spacer()
                Button("Annulla") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Salva") { save() }
                    .buttonStyle(.borderedProminent).tint(Theme.accent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.isEmpty || inventionID == nil || saving)
            }
        }
        .padding(24)
        .frame(width: 560)
    }

    private func save() {
        saving = true
        var body: [String: Any] = [
            "title": title,
            "alive": alive,
            "priority": priority,
            "filingDate": inputFormatter.string(from: filingDate),
        ]
        if let inventionID { body["invention_id"] = inventionID }
        if let tipologiaID { body["tipologia_id"] = tipologiaID }
        if let stepID { body["step_id"] = stepID }
        if let firmID { body["patent_service_firm_id"] = firmID }
        if !filingNumber.isEmpty { body["filingNumber"] = filingNumber }
        if !abstract.isEmpty { body["abstract"] = abstract }

        Task {
            do {
                try await store.create("/api/patents", body: body)
                dismiss()
            } catch {
                errorText = error.localizedDescription
            }
            saving = false
        }
    }
}

// MARK: - Editor multilinea

struct Editor: NSViewRepresentable {
    let placeholder: String
    @Binding var text: String

    init(_ placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        self._text = text
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }
        textView.delegate = context.coordinator
        textView.font = .systemFont(ofSize: 13)
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        scrollView.borderType = .bezelBorder
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView, textView.string != text else { return }
        textView.string = text
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextViewDelegate {
        let parent: Editor
        init(_ parent: Editor) { self.parent = parent }

        func textDidEndEditing(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
        }
    }
}