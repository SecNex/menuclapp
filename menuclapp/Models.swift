//
//  Models.swift
//  menuclapp
//

import Foundation

struct Ticket: Identifiable, Codable, Equatable {
    let id: String
    let ticketNumber: String?
    let subject: String?
    let assignedUserId: String?
    let statusId: String?
    let priority: String?
    let createdDate: Int64?
    let lastModifiedDate: Int64?

    var createdAt: Date? {
        guard let ts = createdDate else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(ts) / 1000)
    }

    var prioritySymbol: String {
        switch priority {
        case "HIGH": return "exclamationmark.circle.fill"
        case "MEDIUM": return "minus.circle.fill"
        case "LOW": return "arrow.down.circle.fill"
        default: return "circle"
        }
    }
}

struct WeclappListResponse<T: Codable>: Codable {
    let result: [T]
}

struct WeclappUser: Codable, Identifiable {
    let id: String
    let email: String?
    let firstName: String?
    let lastName: String?
    let status: String?
    let licenses: [String]?

    var displayName: String {
        [firstName, lastName].compactMap { $0 }.joined(separator: " ")
    }

    var isActive: Bool { status == "ACTIVE" }
    var hasHelpdeskLicense: Bool { licenses?.contains("ADDON_HELPDESK") == true }
}
