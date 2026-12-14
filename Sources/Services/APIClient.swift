import Foundation
import SwiftUI
import AudioToolbox
import UIKit
import UserNotifications
import AVFoundation
import KeychainAccess

@MainActor
final class APIClient: ObservableObject {
    static let baseURL = "https://counterflame-faceit.ciroylicopildi.workers.dev"
    static let botPlayURL = URL(string: "https://t.me/faceitcounterflamebot?start=play")!
    static let botIosLoginURL = URL(string: "https://t.me/faceitcounterflamebot?start=ios")!
    static let boundAdminUDID = "00008150-001A453C2E3A401C"
    private let keychain = Keychain(service: "com.counterflame.faceit")

    @AppStorage("cf_ios_token") var sessionToken: String = "" {
        didSet {
            if sessionToken.isEmpty {
                try? keychain.remove("cf_ios_token")
            } else {
                try? keychain.set(sessionToken, key: "cf_ios_token")
            }
        }
    }
    @AppStorage("cf_admin_device_lock") var adminDeviceLock: String = ""

    init() {
        if sessionToken.isEmpty, let saved = try? keychain.get("cf_ios_token"), !saved.isEmpty {
            sessionToken = saved
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func sendLocalNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
    @Published var feed: PublicFeedResponse?
    @Published var meState: WebAppStateResponse?
    @Published var adminData: AdminOverviewData?
    @Published var isLoading = false
    @Published var toastMessage: String?

    private var pollTask: Task<Void, Never>?
    private var lastAlertedMatchKey: String = ""

    var isLoggedIn: Bool {
        !sessionToken.isEmpty && (meState?.authenticated ?? false)
    }

    var isAuthorizedAdminDevice: Bool {
        guard meState?.isAdmin == true else { return false }
        return adminDeviceLock.isEmpty || adminDeviceLock == Self.boundAdminUDID
    }

    func bindAdminDevice() {
        adminDeviceLock = Self.boundAdminUDID
    }

    func startAutoPolling() {
        pollTask?.cancel()
        pollTask = Task {
            while !Task.isCancelled {
                let fast = meState?.inQueue != nil || meState?.activeMatch != nil
                try? await Task.sleep(nanoseconds: fast ? 4_000_000_000 : 15_000_000_000)
                if Task.isCancelled { break }
                await loadAll()
            }
        }
    }

    func showToast(_ msg: String) {
        toastMessage = msg
        if msg.contains("✅") || msg.contains("🏆") || msg.contains("🎁") {
            CFHaptics.notify(.success)
        } else if msg.contains("❌") || msg.contains("⚠") {
            CFHaptics.notify(.error)
        } else {
            CFHaptics.impact(.light)
        }
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if toastMessage == msg { toastMessage = nil }
        }
    }

    func loadAll() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.loadFeed() }
            if !sessionToken.isEmpty {
                group.addTask { await self.loadMeState() }
            }
        }
    }

    func loadFeed() async {
        isLoading = true
        defer { isLoading = false }
        guard let url = URL(string: "\(Self.baseURL)/api/faceit") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            self.feed = try JSONDecoder().decode(PublicFeedResponse.self, from: data)
        } catch {}
    }

    func loadMeState() async {
        guard !sessionToken.isEmpty, let url = URL(string: "\(Self.baseURL)/api/webapp/state") else { return }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded = try JSONDecoder().decode(WebAppStateResponse.self, from: data)
            self.meState = decoded
            if let m = decoded.activeMatch {
                let alertKey = "\(m.id):\(m.status)"
                if alertKey != lastAlertedMatchKey {
                    lastAlertedMatchKey = alertKey
                    if m.status == "ready_check" || m.status == "live" || (m.status == "veto" && m.veto?.myTurn == true) {
                        AudioServicesPlaySystemSound(1007)
                        CFHaptics.notify(.success)
                        let msg = m.status == "ready_check"
                            ? "O‘yin topildi! 30 soniya ichida Tayyorman tugmasini bosing."
                            : (m.status == "live" ? "Room Code: \(m.room_code ?? "Tayyor")" : "Sizning Map Veto navbatingiz!")
                        sendLocalNotification(title: "⚔️ CounterFlame FACEIT", body: msg)
                    }
                }
            } else {
                lastAlertedMatchKey = ""
            }
            if !decoded.authenticated {
                self.sessionToken = ""
            }
        } catch {}
    }

    func loadAdminOverview() async {
        let res = await callAction(["action": "admin_overview"])
        if let ov = res?.overview {
            self.adminData = ov
        }
    }

    func loginWithCode(_ code: String) async -> Bool {
        guard let url = URL(string: "\(Self.baseURL)/api/ios/login") else { return false }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["code": code])
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(IosLoginResponse.self, from: data)
            if res.ok, let tok = res.token {
                self.sessionToken = tok
                await self.loadMeState()
                showToast("✅ Xush kelibsiz, \(res.nickname ?? "Player")!")
                return true
            } else {
                showToast(res.error ?? "Kod xato")
                return false
            }
        } catch {
            showToast("Tarmoq xatosi")
            return false
        }
    }

    func webAuth(action: String, cfId: String, nick: String, password: String) async -> Bool {
        guard let url = URL(string: "\(Self.baseURL)/api/webapp/auth") else { return false }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "action": action,
            "cfId": cfId,
            "nick": nick,
            "password": password
        ])
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if (obj["ok"] as? Bool) == true, let tok = obj["webToken"] as? String {
                    self.sessionToken = tok
                    await self.loadAll()
                    let bonus = (obj["startBonus"] as? Bool) == true
                    showToast(bonus ? "✅ Profil ochildi! 🎁 START BONUS berildi!" : "✅ Xush kelibsiz!")
                    return true
                }
                showToast((obj["error"] as? String) ?? "Xatolik")
                return false
            }
        } catch {
            showToast("Tarmoq xatosi")
        }
        return false
    }

    func logout() {
        sessionToken = ""
        meState = nil
        adminData = nil
    }

    @discardableResult
    func callAction(_ payload: [String: Any]) async -> ActionResponse? {
        guard !sessionToken.isEmpty, let url = URL(string: "\(Self.baseURL)/api/webapp/action") else {
            showToast("Avval Kabinetdan kiring!")
            return nil
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        req.setValue(Self.boundAdminUDID, forHTTPHeaderField: "X-Admin-Device-UDID")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(ActionResponse.self, from: data)
            if !res.ok, let err = res.error {
                showToast(err)
            } else if String(describing: payload["action"] ?? "") != "admin_overview" {
                await loadMeState()
            }
            return res
        } catch {
            showToast("Tarmoq xatosi")
            return nil
        }
    }

    func searchPlayers(query: String) async -> [LeaderPlayer] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "\(Self.baseURL)/api/player?q=\(encoded)") else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return (try JSONDecoder().decode(PlayerSearchResponse.self, from: data)).players ?? []
        } catch {
            return []
        }
    }

    func fetchPlayerDetail(cfId: String) async -> PlayerDetailResponse? {
        let encoded = cfId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? cfId
        guard let url = URL(string: "\(Self.baseURL)/api/player?cf_id=\(encoded)") else { return nil }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return try JSONDecoder().decode(PlayerDetailResponse.self, from: data)
        } catch {
            return nil
        }
    }
}
