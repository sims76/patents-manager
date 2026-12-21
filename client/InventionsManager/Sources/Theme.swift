import SwiftUI
import Charts

// MARK: - Tema

enum Theme {
    static let accent = Color(red: 0.36, green: 0.42, blue: 0.86)
    static let accentSoft = Color(red: 0.36, green: 0.42, blue: 0.86).opacity(0.12)
    static let green = Color(red: 0.18, green: 0.64, blue: 0.44)
    static let orange = Color(red: 0.90, green: 0.55, blue: 0.15)
    static let red = Color(red: 0.85, green: 0.27, blue: 0.27)
    static let gray = Color.secondary

    static let backgroundGradient = LinearGradient(
        colors: [Color(red: 0.96, green: 0.97, blue: 1.0), Color(red: 0.90, green: 0.92, blue: 0.99)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let headerGradient = LinearGradient(
        colors: [Color(red: 0.28, green: 0.33, blue: 0.75), Color(red: 0.45, green: 0.52, blue: 0.95)],
        startPoint: .leading, endPoint: .trailing
    )

    static func card(cornerRadius: CGFloat = 14) -> some ViewModifier {
        CardModifier(cornerRadius: cornerRadius)
    }

    private struct CardModifier: ViewModifier {
        let cornerRadius: CGFloat
        func body(content: Content) -> some View {
            content
                .padding(16)
                .background(RoundedRectangle(cornerRadius: cornerRadius).fill(Color(.controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius).strokeBorder(Color.gray.opacity(0.15)))
                .shadow(color: Color.black.opacity(0.06), radius: 6, y: 2)
        }
    }
}

extension View {
    func pmCard() -> some View { modifier(Theme.card()) }
}

// MARK: - Componenti riusabili

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.gray)
                .frame(width: 150, alignment: .leading)
            Text(value)
                .font(.system(size: 13))
                .textSelection(.enabled)
            Spacer()
        }
    }
}

struct Badge: View {
    let text: String
    var color: Color = Theme.accent

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }
}

struct SectionHeader: View {
    let title: String
    var systemImage: String?
    var count: Int?

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage).foregroundStyle(Theme.accent)
            }
            Text(title).font(.system(size: 15, weight: .bold))
            if let count {
                Text("\(count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(Theme.accent))
            }
            Spacer()
        }
        .padding(.top, 8)
    }
}

/// Link a una scheda di dettaglio: inventore, invenzione, deposito, struttura, titolare.
struct EntityLink: View {
    enum Target: Hashable {
        case invention(Int)
        case patent(Int)
        case inventor(Int)
        case structure(Int)
        case applicant(Int)
        case firm(Int)
    }

    let target: Target
    let title: String
    var icon: String?

    var body: some View {
        NavigationLink(value: target) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon).foregroundStyle(Theme.accent) }
                Text(title)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(Theme.gray)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct StatTile: View {
    let title: String
    let value: String
    var icon: String = "chart.bar"
    var color: Color = Theme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).font(.system(size: 18)).foregroundStyle(color)
            Text(value).font(.system(size: 24, weight: .bold))
            Text(title).font(.system(size: 12)).foregroundStyle(Theme.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .pmCard()
    }
}

struct EmptyPlaceholder: View {
    let text: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray").font(.system(size: 32)).foregroundStyle(Theme.gray)
            Text(text).foregroundStyle(Theme.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorBanner: View {
    let message: String
    var onDismiss: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.red)
            Text(message).font(.system(size: 12))
            Spacer()
            Button(action: onDismiss) { Image(systemName: "xmark") }
                .buttonStyle(.plain)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.red.opacity(0.1)))
        .padding(.horizontal)
    }
}