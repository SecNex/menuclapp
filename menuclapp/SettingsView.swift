//
//  SettingsView.swift
//  menuclapp
//

import SwiftUI

struct SettingsView: View {
    @Environment(TicketStore.self) private var store

    @State private var tenantURL = ""
    @State private var apiKey = ""
    @State private var userId = ""
    @State private var pollInterval = 60
    @State private var showApiKey = false
    @State private var isFetchingUser = false
    @State private var fetchError: String?
    @State private var saved = false
    @State private var availableUsers: [WeclappUser] = []
    @State private var showUserPicker = false

    private var hasChanges: Bool {
        tenantURL != store.tenantURL ||
        apiKey != store.apiKey ||
        userId != store.userId ||
        pollInterval != store.pollInterval
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "ticket.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("MenuClapp")
                        .font(.title2.bold())
                    Text("Weclapp Ticket Monitor")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Link("secnex.io", destination: URL(string: "https://secnex.io")!)
                        .font(.caption)
                    Link("support@secnex.io", destination: URL(string: "mailto:support@secnex.io")!)
                        .font(.caption)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)

            Divider()

            ScrollView {
                VStack(spacing: 16) {
                    SettingsCard(title: "API Connection", icon: "network") {
                        SettingsRow(icon: "globe", label: "Tenant URL") {
                            TextField("example.weclapp.com", text: $tenantURL)
                                .textFieldStyle(.plain)
                                .autocorrectionDisabled()
                        }
                        Divider().padding(.leading, 36)
                        SettingsRow(icon: "key.fill", label: "API Key") {
                            HStack {
                                Group {
                                    if showApiKey {
                                        TextField("Your API key", text: $apiKey)
                                    } else {
                                        SecureField("Your API key", text: $apiKey)
                                    }
                                }
                                .textFieldStyle(.plain)
                                .autocorrectionDisabled()
                                Button {
                                    showApiKey.toggle()
                                } label: {
                                    Image(systemName: showApiKey ? "eye.slash" : "eye")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    SettingsCard(title: "User", icon: "person.fill") {
                        SettingsRow(icon: "person.badge.key.fill", label: "Assignee") {
                            HStack(spacing: 8) {
                                Group {
                                    if let user = availableUsers.first(where: { $0.id == userId }) {
                                        Text(user.displayName)
                                            .foregroundStyle(.primary)
                                    } else if !userId.isEmpty {
                                        Text("ID: \(userId)")
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("Select…")
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Button {
                                    Task { await fetchAndPickUser() }
                                } label: {
                                    Group {
                                        if isFetchingUser {
                                            ProgressView().scaleEffect(0.65)
                                        } else {
                                            Label("Select", systemImage: "chevron.up.chevron.down")
                                                .labelStyle(.titleOnly)
                                        }
                                    }
                                    .frame(width: 72, height: 18)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(tenantURL.isEmpty || apiKey.isEmpty || isFetchingUser)
                                .menuIndicator(.hidden)
                                .popover(isPresented: $showUserPicker, arrowEdge: .bottom) {
                                    userPickerPopover
                                }
                            }
                        }
                    }

                    if let error = fetchError {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(error)
                                .foregroundStyle(.secondary)
                        }
                        .font(.caption)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    SettingsCard(title: "Anzeige", icon: "eye") {
                        SettingsRow(icon: "square.grid.2x2.fill", label: "Overlay") {
                            HStack {
                                Text("Kennzahlen einblenden")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Toggle("", isOn: Binding(
                                    get: { store.showOverlay },
                                    set: { store.showOverlay = $0 }
                                ))
                                .labelsHidden()
                            }
                        }
                    }

                    SettingsCard(title: "Refresh Intervwittal", icon: "clock.arrow.2.circlepath") {
                        VStack(alignment: .leading, spacing: 10) {
                            Picker("", selection: $pollInterval) {
                                Text("30 sec").tag(30)
                                Text("1 min").tag(60)
                                Text("5 min").tag(300)
                                Text("15 min").tag(900)
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()

                            Text("How often to poll the server for new tickets.")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(12)
                    }
                }
                .padding(16)
                .animation(.easeInOut(duration: 0.2), value: fetchError)
            }

            Divider()

            HStack {
                if saved {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Saved")
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                    .transition(.opacity)
                }
                Spacer()
                Button("Reset") { loadFromStore() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .disabled(!hasChanges)

                Button("Save") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(tenantURL.isEmpty || apiKey.isEmpty || userId.isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(width: 440)
        .onAppear { loadFromStore() }
    }

    private func loadFromStore() {
        tenantURL = store.tenantURL
        apiKey = store.apiKey
        userId = store.userId
        pollInterval = store.pollInterval
    }

    private func fetchAndPickUser() async {
        guard availableUsers.isEmpty else {
            showUserPicker = true
            return
        }
        isFetchingUser = true
        fetchError = nil
        do {
            availableUsers = try await store.fetchActiveUsers(tenantURL: tenantURL, apiKey: apiKey)
            showUserPicker = true
        } catch {
            fetchError = error.localizedDescription
        }
        isFetchingUser = false
    }

    private var userPickerPopover: some View {
        VStack(spacing: 0) {
            Text("Select assignee")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.vertical, 8)
            Divider()
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(availableUsers) { user in
                        Button {
                            userId = user.id
                            showUserPicker = false
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(user.displayName)
                                        .font(.callout)
                                    Text(user.email ?? "")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if user.id == userId {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.accentColor)
                                        .font(.caption.bold())
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .background(user.id == userId ? Color.accentColor.opacity(0.08) : .clear)
                        if user.id != availableUsers.last?.id { Divider() }
                    }
                }
            }
            .frame(maxHeight: 240)
        }
        .frame(width: 280)
    }

    private func save() {
        store.tenantURL = tenantURL
        store.apiKey = apiKey
        store.userId = userId
        store.pollInterval = pollInterval
        store.startPolling()
        Task { await store.fetchTickets() }
        withAnimation { saved = true }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { saved = false }
        }
    }
}

// MARK: - Components

struct SettingsCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(Color.accentColor)
                    .font(.caption.bold())
                Text(title)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 6)

            VStack(spacing: 0) {
                content()
            }
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.separator, lineWidth: 0.5)
            )
        }
    }
}

struct SettingsRow<Content: View>: View {
    let icon: String
    let label: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(label)
                .foregroundStyle(.primary)
                .frame(width: 90, alignment: .leading)
            content()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
