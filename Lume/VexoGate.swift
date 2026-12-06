import CryptoKit
import Security
import SwiftData
import SwiftUI

/// Zugang nur über vexo-player.de. Die App zeigt den Schnellcode und holt Xtream, M3U oder Portal von der Seite.
enum VexoLink {
    private static let alpha = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    private static let key = "vexo.device.mac"

    struct Account {
        var name: String
        var kind: String
        var host: String
        var user: String
        var pass: String
        var url: String
        var portal: String
        var mac: String
        var locked: Bool
    }

    static func mac() -> String {
        if let saved = UserDefaults.standard.string(forKey: key), saved.count == 12 { return saved }
        var bytes = [UInt8](repeating: 0, count: 6)
        _ = SecRandomCopyBytes(kSecRandomDefault, 6, &bytes)
        bytes[0] = (bytes[0] & 0xFE) | 0x02
        let hex = bytes.map { String(format: "%02X", $0) }.joined()
        UserDefaults.standard.set(hex, forKey: key)
        return hex
    }

    static func shownCode() -> String {
        let hex = mac()
        guard let n0 = UInt64(hex, radix: 16) else { return "" }
        var n = n0
        var out = ""
        for _ in 0 ..< 10 {
            out.insert(alpha[Int(n % 32)], at: out.startIndex)
            n /= 32
        }
        guard out.count == 10 else { return out }
        return "\(out.prefix(5)) \(out.suffix(5))"
    }

    static func pull() async -> Account? {
        let id = mac()
        let digest = SHA256.hash(data: Data("Vexo-Api-2026|\(id)".utf8))
        let sig = digest.prefix(16).map { String(format: "%02x", $0) }.joined()
        var parts = URLComponents(string: "https://vexo-player.de/api.php")
        parts?.queryItems = [
            URLQueryItem(name: "id", value: id),
            URLQueryItem(name: "sig", value: sig),
            URLQueryItem(name: "model", value: "Apple iPhone"),
            URLQueryItem(name: "app", value: "full"),
            URLQueryItem(name: "ver", value: "ios-lume")
        ]
        guard let url = parts?.url else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        guard let (data, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let locked = (obj["locked"] as? Bool) == true || (obj["ok"] as? Bool) != true
        func text(_ keys: String...) -> String {
            for key in keys {
                if let s = obj[key] as? String {
                    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty { return t }
                }
            }
            return ""
        }
        let name = text("name", "title")
        return Account(
            name: name.isEmpty ? "Vexo" : name,
            kind: text("kind").lowercased(),
            host: text("host", "server"),
            user: text("user", "username"),
            pass: text("pass", "password"),
            url: text("url", "m3u"),
            portal: text("portal"),
            mac: text("mac"),
            locked: locked
        )
    }

    /// Schreibt den Zugang der Seite in die erste Playlist. Legt keine zweite an.
    @MainActor
    static func apply(_ account: Account, to playlists: [Playlist], in context: ModelContext) -> Bool {
        guard !account.locked, let playlist = make(account) else { return false }
        if let have = playlists.first {
            guard changed(have, playlist) else { return false }
            have.name = playlist.name
            have.serverURL = playlist.serverURL
            have.username = playlist.username
            have.password = playlist.password
            have.sourceTypeRaw = playlist.sourceTypeRaw
            have.epgURL = playlist.epgURL
            have.macAddress = playlist.macAddress
            have.lastSyncDate = nil
            AutoSync.addedThisSession.insert(have.id)
            EPGSourceReconciler.reconcile(have, in: context)
            try? context.save()
            return true
        }
        context.insert(playlist)
        AutoSync.addedThisSession.insert(playlist.id)
        EPGSourceReconciler.reconcile(playlist, in: context)
        try? context.save()
        return true
    }

    private static func make(_ account: Account) -> Playlist? {
        switch account.kind {
        case "m3u":
            guard account.url.hasPrefix("http://") || account.url.hasPrefix("https://") else { return nil }
            return Playlist(name: account.name, m3uURL: account.url)
        case "stalker":
            guard !account.portal.isEmpty, !account.mac.isEmpty else { return nil }
            return Playlist(
                name: account.name,
                portalURL: account.portal,
                macAddress: account.mac,
                username: account.user,
                password: account.pass
            )
        default:
            guard !account.host.isEmpty, !account.user.isEmpty, !account.pass.isEmpty else { return nil }
            return Playlist(name: account.name, serverURL: account.host, username: account.user, password: account.pass)
        }
    }

    private static func changed(_ have: Playlist, _ next: Playlist) -> Bool {
        have.serverURL != next.serverURL
            || have.username != next.username
            || have.password != next.password
            || have.sourceTypeRaw != next.sourceTypeRaw
            || have.macAddress != next.macAddress
            || have.name != next.name
    }
}

struct VexoGateView: View {
    var isModal = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var playlists: [Playlist]

    @State private var message = "Die Seite wird gefragt …"

    var body: some View {
        VStack(spacing: 18) {
            Text("Vexo")
                .font(.largeTitle.bold())
            Text("Diesen Code auf vexo-player.de beim Gerät eintragen. Xtream, M3U und Portal legt nur die Seite an.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text(VexoLink.shownCode())
                .font(.system(size: 34, weight: .bold, design: .monospaced))
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await poll() }
    }

    private func poll() async {
        while !Task.isCancelled {
            if let account = await VexoLink.pull() {
                if account.locked {
                    message = "Dieses Gerät ist auf der Seite noch nicht freigeschaltet."
                } else if VexoLink.apply(account, to: playlists, in: modelContext) {
                    if isModal { dismiss() }
                    return
                } else if playlists.isEmpty {
                    message = "Auf der Seite ist noch kein Zugang hinterlegt."
                } else {
                    message = "Der Zugang auf der Seite ist schon dieser."
                }
            } else {
                message = "Keine Verbindung. Der Code bleibt gleich."
            }
            try? await Task.sleep(nanoseconds: 4_000_000_000)
        }
    }
}
