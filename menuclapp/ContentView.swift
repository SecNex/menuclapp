//
//  ContentView.swift
//  menuclapp
//

import SwiftUI

struct ContentView: View {
    @Environment(TicketStore.self) private var store
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(spacing: 0) {
            header
            filterBar
            Divider()
            body_content
            footer
        }
        .frame(width: 380)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "ticket.fill")
                .foregroundStyle(Color.accentColor)
                .font(.system(size: 15, weight: .semibold))

            Text(store.activeFilter.label)
                .font(.system(size: 13, weight: .semibold))

            if store.ticketCount > 0 {
                Text("\(store.ticketCount)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor, in: Capsule())
                    .transition(.scale.combined(with: .opacity))
            }

            Spacer()

            if store.isLoading {
                ProgressView()
                    .scaleEffect(0.6)
                    .frame(width: 16, height: 16)
            }

            Button {
                Task { await store.fetchTickets() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(store.isLoading)
            .help("Refresh")

            Button {
                openSettings()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .animation(.easeInOut(duration: 0.2), value: store.ticketCount)
    }

    // MARK: Filter bar

    private var filterBar: some View {
        HStack(spacing: 4) {
            ForEach(TicketFilter.allCases, id: \.self) { mode in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        store.activeFilter = mode
                    }
                } label: {
                    Text(mode.label)
                        .font(.system(size: 12, weight: store.activeFilter == mode ? .semibold : .regular))
                        .foregroundStyle(store.activeFilter == mode ? Color.accentColor : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background {
                            if store.activeFilter == mode {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.accentColor.opacity(0.12))
                            }
                        }
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    // MARK: Body

    @ViewBuilder
    private var body_content: some View {
        if !store.isConfigured {
            emptyState(
                icon: "gear.badge.questionmark",
                title: "Not configured",
                message: "Add your API credentials to get started.",
                buttonLabel: "Open Settings",
                action: { openSettings() }
            )
        } else if let error = store.errorMessage {
            emptyState(
                icon: "exclamationmark.triangle.fill",
                iconColor: .orange,
                title: "Error",
                message: error
            )
        } else if store.tickets.isEmpty && !store.isLoading {
            emptyState(
                icon: store.activeFilter == .assignedToMe ? "tray" : "checkmark.circle",
                iconColor: store.activeFilter == .assignedToMe ? .secondary : .green,
                title: store.activeFilter == .assignedToMe ? "All clear" : "No unassigned tickets",
                message: store.activeFilter == .assignedToMe ? "No tickets assigned to you." : "Every ticket has an assignee."
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(store.tickets) { ticket in
                        TicketRow(ticket: ticket)
                            .onTapGesture { store.openTicketInBrowser(ticket) }
                    }
                }
                .padding(.vertical, 6)
            }
            .frame(maxHeight: 420)
        }
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            if let updated = store.lastUpdated {
                Label(
                    "Updated \(updated, format: .dateTime.hour().minute())",
                    systemImage: "clock"
                )
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .labelStyle(.titleAndIcon)
            }
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.background.secondary)
    }

    // MARK: Empty state

    private func emptyState(
        icon: String,
        iconColor: Color = .secondary,
        title: String,
        message: String,
        buttonLabel: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundStyle(iconColor)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            if let label = buttonLabel, let action {
                Button(label, action: action)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 160)
        .padding(.vertical, 12)
    }
}

// MARK: - Ticket Row

struct TicketRow: View {
    let ticket: Ticket
    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            priorityBar

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    if let number = ticket.ticketNumber {
                        Text(number)
                            .font(.system(size: 10, weight: .medium).monospaced())
                            .foregroundStyle(.tertiary)
                    }
                    Spacer()
                    if let date = ticket.createdAt {
                        Text(date, format: .dateTime.day().month())
                            .font(.system(size: 10))
                            .foregroundStyle(.quaternary)
                    }
                }

                if let subject = ticket.subject {
                    Text(subject)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(isHovered ? Color.primary.opacity(0.05) : .clear)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    private var priorityBar: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(priorityColor)
            .frame(width: 3, height: 36)
            .padding(.top, 2)
    }

    private var priorityColor: Color {
        switch ticket.priority {
        case "HIGH":   return .red
        case "MEDIUM": return .orange
        case "LOW":    return .blue
        default:       return Color.primary.opacity(0.15)
        }
    }
}
