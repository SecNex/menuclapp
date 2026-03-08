//
//  menuclappApp.swift
//  menuclapp
//

import SwiftUI

@main
struct menuclappApp: App {
    @State private var ticketStore = TicketStore()
    @State private var overlayController = OverlayWindowController()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environment(ticketStore)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: ticketStore.ticketCount > 0 ? "ticket.fill" : "ticket")
                if ticketStore.ticketCount > 0 {
                    Text("\(ticketStore.ticketCount)")
                        .font(.caption.bold())
                }
            }
            .onAppear {
                overlayController.startObserving(store: ticketStore)
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(ticketStore)
        }
    }
}
