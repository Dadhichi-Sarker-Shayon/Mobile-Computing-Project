# ChoreBoard

ChoreBoard is an iOS app for roommates who share bills. It keeps track of every shared bill, who paid it, how it is split and how much each person still owes. Made for the CSE 3218 (Mobile Computing Laboratory) project at KUET.

## Features

- Register and log in with email and password (Firebase Authentication)
- Add, edit, delete and settle bills stored in Cloud Firestore
- Split a bill equally or by percentage for each bill category
- Record partial payments and see how much is left on each bill
- Pending and settled bills shown separately
- Balance of each roommate and a "who owes whom" list
- Monthly bill templates loaded from a local JSON file, plus custom templates

## Built With

- Swift and SwiftUI (MVVM)
- Firebase Authentication and Cloud Firestore (firebase-ios-sdk 12.19.3, Swift Package Manager)
- JSON parsing with Codable
- Xcode 27, iOS 27.2

## Project Structure

```
ChoreBoard/
  ChoreBoard.xcodeproj
  ChoreBoard/
    ChoreBoardApp.swift
    bill_templates.json
    Models/        Bill, Roommate, BillTemplate
    ViewModels/    AuthViewModel, BillViewModel, TemplateViewModel
    Views/         Login, Bills, Bill Detail, Balances, Roommates, Templates
docs/              Project report
screenshots/       App screenshots
```

## How to Run

1. Clone the repository and open `ChoreBoard/ChoreBoard.xcodeproj` in Xcode.
2. Create a Firebase project and add an iOS app with the bundle ID `com.example.ChoreBoard`.
3. Download `GoogleService-Info.plist` from the Firebase console and put it in `ChoreBoard/ChoreBoard/`.
4. In the Firebase console, enable Email/Password sign-in and create a Firestore database.
5. Add these Firestore rules so each user can only access their own data:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{collection}/{docId} {
      allow read, update, delete: if request.auth != null
                                  && resource.data.userId == request.auth.uid;
      allow create: if request.auth != null
                    && request.resource.data.userId == request.auth.uid;
    }
  }
}
```

6. Select your team under Signing & Capabilities, then build and run.

## Screenshots

| Login | Bills | Bill Detail | Balances |
| --- | --- | --- | --- |
| ![Login](screenshots/02-login.png) | ![Bills](screenshots/04-bills.png) | ![Bill detail](screenshots/06-bill-partial-payment.png) | ![Balances](screenshots/08-balances-summary.png) |

| New Bill | Roommates | Split Percentages | Templates |
| --- | --- | --- | --- |
| ![New bill](screenshots/05-new-bill.png) | ![Roommates](screenshots/11-roommates.png) | ![Split](screenshots/12-split-percentages.png) | ![Templates](screenshots/13-templates.png) |

## Author

Dadhichi Sarker Shayon
