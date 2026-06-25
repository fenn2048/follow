//
//  FollowApp.swift
//  Follow
//
//  Created by westone on 2026/6/25.
//

import SwiftUI
import CoreData

@main
struct FollowApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
