//
//  LoginView.swift
//  ChoreBoard
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var isRegistering = false

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("ChoreBoard")
                .font(.largeTitle).bold()
            Text("Split electricity, gas & other bills with your roommates")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("Email", text: $email)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            SecureField("Password (min 6 characters)", text: $password)
                .textFieldStyle(.roundedBorder)

            if let error = authViewModel.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task {
                    if isRegistering {
                        await authViewModel.signUp(email: email, password: password)
                    } else {
                        await authViewModel.signIn(email: email, password: password)
                    }
                }
            } label: {
                Text(isRegistering ? "Register" : "Login")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(email.isEmpty || password.isEmpty)

            Button(isRegistering ? "Already have an account? Login" : "New here? Register") {
                isRegistering.toggle()
                authViewModel.errorMessage = nil
            }
            .font(.footnote)
        }
        .padding(24)
    }
}

#Preview {
    LoginView().environmentObject(AuthViewModel())
}
