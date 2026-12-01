//
//  ChoreBoardApp.swift
//  ChoreBoard
//
//  Created by Md Sabbir Hossain on 27/11/26.
//

import SwiftUI
import UIKit
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseApp.configure()
        print("Configured Firebase!")
        return true
    }
}

@main
struct ChoreBoardApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var authViewModel = AuthViewModel()
    @State private var showingLanding = true

    var body: some Scene {
        WindowGroup {
            Group {
                if showingLanding {
                    LandingView {
                        withAnimation {
                            showingLanding = false
                        }
                    }
                } else if authViewModel.isSignedIn {
                    MainTabView()
                        .environmentObject(authViewModel)
                } else {
                    LoginView()
                        .environmentObject(authViewModel)
                }
            }
        }
    }
}
