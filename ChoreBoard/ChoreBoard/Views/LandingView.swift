//
//  LandingView.swift
//  ChoreBoard
//

import SwiftUI

struct LandingView: View {
    let onContinue: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            Image(systemName: "house.and.flag.fill")
                .font(.system(size: 64))
                .foregroundStyle(.white)
                .frame(width: 120, height: 120)
                .background(
                    LinearGradient(
                        colors: [.blue, .teal],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: .blue.opacity(0.25), radius: 14, y: 6)
                .scaleEffect(appeared ? 1.0 : 0.88)
                .opacity(appeared ? 1.0 : 0.0)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onContinue()
        }
        .task {
            withAnimation(.easeOut(duration: 0.4)) {
                appeared = true
            }
            try? await Task.sleep(for: .seconds(1.5))
            onContinue()
        }
    }
}

#Preview {
    LandingView(onContinue: {})
}
