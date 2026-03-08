//
//  WeclappService.swift
//  menuclapp
//

import Foundation

enum WeclappError: LocalizedError {
    case invalidConfiguration
    case invalidURL
    case httpError(Int)
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidConfiguration: return "API credentials not configured"
        case .invalidURL: return "Invalid API URL"
        case .httpError(let code): return "HTTP error \(code)"
        case .decodingError(let e): return "Data error: \(e.localizedDescription)"
        }
    }
}

struct WeclappService {
    let tenantURL: String
    let apiKey: String

    // Ephemeral session: no URLCache, no cookie storage, no credential storage
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }()

    private var baseURL: String {
        let host = tenantURL
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
        return "https://\(host)/webapp/api/v1"
    }

    private func makeRequest(path: String, queryItems: [URLQueryItem] = []) throws -> URLRequest {
        var components = URLComponents(string: "\(baseURL)\(path)")
        if !queryItems.isEmpty {
            components?.queryItems = queryItems
        }
        guard let url = components?.url else { throw WeclappError.invalidURL }
        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "AuthenticationToken")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    func fetchActiveUsers() async throws -> [WeclappUser] {
        let request = try makeRequest(
            path: "/user",
            queryItems: [
                URLQueryItem(name: "status-eq", value: "ACTIVE"),
                URLQueryItem(name: "pageSize", value: "100")
            ]
        )
        let (data, response) = try await WeclappService.session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw WeclappError.httpError(http.statusCode)
        }
        do {
            let decoded = try JSONDecoder().decode(WeclappListResponse<WeclappUser>.self, from: data)
            return decoded.result
                .filter { $0.isActive && $0.hasHelpdeskLicense }
                .sorted { $0.displayName < $1.displayName }
        } catch {
            throw WeclappError.decodingError(error)
        }
    }

    func fetchUnassignedTickets() async throws -> [Ticket] {
        let request = try makeRequest(
            path: "/ticket",
            queryItems: [
                URLQueryItem(name: "assignedUserId-null", value: "true"),
                URLQueryItem(name: "pageSize", value: "100"),
                URLQueryItem(name: "sort", value: "-createdDate")
            ]
        )
        let (data, response) = try await WeclappService.session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw WeclappError.httpError(http.statusCode)
        }
        do {
            let decoded = try JSONDecoder().decode(WeclappListResponse<Ticket>.self, from: data)
            return decoded.result
        } catch {
            throw WeclappError.decodingError(error)
        }
    }

    func fetchTickets(assignedUserId: String) async throws -> [Ticket] {
        let request = try makeRequest(
            path: "/ticket",
            queryItems: [
                URLQueryItem(name: "assignedUserId-eq", value: assignedUserId),
                URLQueryItem(name: "pageSize", value: "100"),
                URLQueryItem(name: "sort", value: "-createdDate")
            ]
        )
        let (data, response) = try await WeclappService.session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw WeclappError.httpError(http.statusCode)
        }
        do {
            let decoded = try JSONDecoder().decode(WeclappListResponse<Ticket>.self, from: data)
            return decoded.result
        } catch {
            throw WeclappError.decodingError(error)
        }
    }
}
