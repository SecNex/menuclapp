//
//  TicketStore.swift
//  menuclapp
//

import Foundation
import UserNotifications
import AppKit

enum TicketFilter: String, CaseIterable {
    case assignedToMe = "assignedToMe"
    case unassigned   = "unassigned"

    var label: String {
        switch self {
        case .assignedToMe: return "My Tickets"
        case .unassigned:   return "Unassigned"
        }
    }
}

@Observable
class TicketStore {
    var tickets: [Ticket] = []
    var isLoading = false
    var errorMessage: String?
    var lastUpdated: Date?

    var activeFilter: TicketFilter = .assignedToMe {
        didSet {
            UserDefaults.standard.set(activeFilter.rawValue, forKey: "ticketFilter")
            Task { await fetchTickets() }
        }
    }

    var tenantURL: String {
        get { UserDefaults.standard.string(forKey: "tenantURL") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "tenantURL") }
    }

    var userId: String {
        get { UserDefaults.standard.string(forKey: "userId") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "userId") }
    }

    var pollInterval: Int {
        get {
            let v = UserDefaults.standard.integer(forKey: "pollInterval")
            return v > 0 ? v : 60
        }
        set { UserDefaults.standard.set(newValue, forKey: "pollInterval") }
    }

    private var _apiKey: String = KeychainHelper.load(forKey: "apiKey") ?? ""
    var apiKey: String {
        get { _apiKey }
        set { _apiKey = newValue; KeychainHelper.save(newValue, forKey: "apiKey") }
    }

    private var _showOverlay: Bool = UserDefaults.standard.bool(forKey: "showOverlay")
    var showOverlay: Bool {
        get { _showOverlay }
        set { _showOverlay = newValue; UserDefaults.standard.set(newValue, forKey: "showOverlay") }
    }

    var assignedTicketCount: Int = 0
    var unassignedTicketCount: Int = 0

    var isConfigured: Bool {
        !tenantURL.isEmpty && !apiKey.isEmpty && !userId.isEmpty
    }

    var ticketCount: Int { tickets.count }

    private var pollingTask: Task<Void, Never>?
    private var knownTicketIds: Set<String> = []

    init() {
        if let raw = UserDefaults.standard.string(forKey: "ticketFilter"),
           let saved = TicketFilter(rawValue: raw) {
            activeFilter = saved
        }
        Task {
            try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        }
        startPolling()
    }

    func startPolling() {
        pollingTask?.cancel()
        guard isConfigured else { return }
        pollingTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.fetchTickets()
                try? await Task.sleep(for: .seconds(self.pollInterval))
            }
        }
    }

    func fetchTickets() async {
        guard isConfigured else {
            errorMessage = "Please configure your API credentials in Settings"
            return
        }
        let service = WeclappService(tenantURL: tenantURL, apiKey: apiKey)
        isLoading = true
        errorMessage = nil
        do {
            async let assignedFetch = service.fetchTickets(assignedUserId: userId)
            async let unassignedFetch = service.fetchUnassignedTickets()
            let (assignedResult, unassignedResult) = try await (assignedFetch, unassignedFetch)

            assignedTicketCount = assignedResult.count
            unassignedTicketCount = unassignedResult.count

            let fetched = activeFilter == .assignedToMe ? assignedResult : unassignedResult

            // Notifications always track assigned tickets
            let assignedIds = Set(assignedResult.map(\.id))
            let addedIds = assignedIds.subtracting(knownTicketIds)
            if !knownTicketIds.isEmpty && !addedIds.isEmpty {
                let newTickets = assignedResult.filter { addedIds.contains($0.id) }
                await notifyNewTickets(newTickets)
            }
            knownTicketIds = assignedIds

            tickets = fetched
            lastUpdated = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func fetchActiveUsers(tenantURL: String? = nil, apiKey: String? = nil) async throws -> [WeclappUser] {
        let service = WeclappService(
            tenantURL: tenantURL ?? self.tenantURL,
            apiKey: apiKey ?? self.apiKey
        )
        return try await service.fetchActiveUsers()
    }

    func openTicketInBrowser(_ ticket: Ticket) {
        let host = tenantURL
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
        let urlString = "https://\(host)/app/ticket/\(ticket.id)"
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }

    private func notifyNewTickets(_ newTickets: [Ticket]) async {
        for ticket in newTickets {
            let content = UNMutableNotificationContent()
            content.title = "New ticket assigned"
            let parts = [ticket.ticketNumber, ticket.subject].compactMap { $0 }
            content.body = parts.joined(separator: " – ")
            content.sound = .default
            let request = UNNotificationRequest(
                identifier: ticket.id,
                content: content,
                trigger: nil
            )
            try? await UNUserNotificationCenter.current().add(request)
        }
    }
}
