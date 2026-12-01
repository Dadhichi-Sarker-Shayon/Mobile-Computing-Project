//
//  MainTabView.swift
//  BillSplit
//
//  Tabs: Bills | Balances | Roommates | Templates
//

import SwiftUI
import FirebaseAuth

struct MainTabView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var billViewModel = BillViewModel()
    @StateObject private var templateViewModel = TemplateViewModel()

    var body: some View {
        TabView {
            BillListView()
                .tabItem { Label("Bills", systemImage: "list.bullet.rectangle") }

            BalancesView()
                .tabItem { Label("Balances", systemImage: "scalemass") }

            RoommatesView()
                .tabItem { Label("Roommates", systemImage: "person.2") }

            TemplatesView()
                .tabItem { Label("Templates", systemImage: "doc.on.doc") }
        }
        .environmentObject(billViewModel)
        .environmentObject(templateViewModel)
        .onAppear {
            if let uid = authViewModel.user?.uid {
                billViewModel.startListening(userId: uid)
                templateViewModel.setUserId(uid)
            }
        }
        .onDisappear {
            billViewModel.stopListening()
        }
    }
}
