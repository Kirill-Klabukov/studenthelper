//
//  studenthelperApp.swift
//  studenthelper
//
//  Created by Kirill on 09/03/2026.
//

import SwiftUI

@main
struct studenthelperApp: App {
    @StateObject private var appContainer = AppContainer()

    var body: some Scene {
        WindowGroup {
            LectureListView(viewModel: appContainer.makeLectureListViewModel())
                .environmentObject(appContainer)
                .tint(AppTheme.accent)
        }
    }
}
