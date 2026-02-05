//
//  MusettiAppApp.swift
//  MusettiApp
//
//  Created by Тамерлан Уалихайим on 05.02.2026.
//

import SwiftUI

@main
struct MusettiAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(CartViewModel())
        }
    }
}
