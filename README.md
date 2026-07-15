# 💸 Smart Expense Splitter — Full Flutter App

> A production-ready expense splitting app with an intelligent **Debt Simplification Algorithm** that minimizes the number of payments required between group members.

---

## 🏗️ Project Structure

```
lib/
├── main.dart                        ← App entry + Firebase init + Auth gate
├── theme/
│   └── app_theme.dart               ← Full dark theme, colors, gradients
├── models/
│   ├── user_model.dart              ← User data model
│   ├── group_model.dart             ← Group + GroupMember models
│   └── expense_model.dart           ← Expense, Split, Settlement, Balance models
├── services/
│   ├── auth_service.dart            ← Firebase Auth (signup/login/logout/reset)
│   └── firestore_service.dart       ← All Firestore CRUD operations
├── algorithms/
│   └── debt_simplifier.dart         ← ⭐ THE CORE ALGORITHM
├── widgets/
│   └── app_widgets.dart             ← Reusable UI components
└── screens/
    ├── login.dart                   ← Login screen with forgot password
    ├── signup.dart                  ← Signup screen
    ├── home_screen.dart             ← Dashboard with group list
    ├── create_group_screen.dart     ← Create group with member search
    ├── group_screen.dart            ← Group detail (3 tabs)
    ├── add_expense_screen.dart      ← Add expense with 4 split modes
    └── settlement_screen.dart       ← ⭐ Settlement report + algorithm visualization
```

---

## 🔥 Firebase Setup (REQUIRED — do this first)

### Step 1: Create Firebase Project

1. Go to [https://console.firebase.google.com](https://console.firebase.google.com)
2. Click **"Add project"** → name it `smart-expense-splitter`
3. Disable Google Analytics (optional) → **Create project**

### Step 2: Add Android App

1. In Firebase Console → **Project Settings** → **Your apps** → Android icon
2. Enter Android package name: `com.yourname.smart_expense_splitter`
   - Match this to your `android/app/build.gradle` → `applicationId`
3. Download `google-services.json`
4. Put it at: `android/app/google-services.json`

### Step 3: Add iOS App (if needed)

1. Click iOS icon in Firebase Console
2. Enter Bundle ID: `com.yourname.smartExpenseSplitter`
3. Download `GoogleService-Info.plist`
4. Put it at: `ios/Runner/GoogleService-Info.plist`

### Step 4: Enable Authentication

1. Firebase Console → **Authentication** → **Get Started**
2. **Sign-in method** → Enable **Email/Password**

### Step 5: Create Firestore Database

1. Firebase Console → **Firestore Database** → **Create database**
2. Choose **Start in production mode** → Select your region
3. Go to **Rules** tab → Paste contents of `firestore.rules` → **Publish**

### Step 6: Add Firebase to Android build files

**`android/build.gradle`** (project-level):
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

**`android/app/build.gradle`** (app-level):
```gradle
apply plugin: 'com.google.gms.google-services'

android {
    compileSdkVersion 34
    defaultConfig {
        applicationId "com.yourname.smart_expense_splitter"
        minSdkVersion 21
        targetSdkVersion 34
    }
}
```

---

## 📦 Install Dependencies

```bash
flutter pub get
```

---

## 🚀 Run the App

```bash
flutter run
```

---

## 🧠 The Debt Simplification Algorithm (Core Feature)

Located in `lib/algorithms/debt_simplifier.dart`.

### Problem
If 5 friends all paid for different things, naively you'd need up to 20 separate payments to settle up.

### Solution: Greedy Net-Balance Matching

**Step 1:** Compute each person's **net balance**
- Net balance = Total they paid − Total they owe
- Positive → they are owed money (creditor)
- Negative → they owe money (debtor)

**Step 2:** Sort creditors and debtors by amount (largest first)

**Step 3:** Greedily match largest debtor to largest creditor
- Transfer `min(creditor_amount, debtor_amount)`
- Advance to next person when fully settled

### Example
```
Group: Rahul, Aditi, Sam — Total: ₹900

Expenses:
  - Rahul paid ₹600 for dinner → split 3 ways (₹200 each)
  - Aditi paid ₹300 for taxi → split 3 ways (₹100 each)

Net Balances:
  Rahul:  paid 600, owes 300 → net +300 (creditor)
  Aditi:  paid 300, owes 400 → net -100 (debtor)
  Sam:    paid 0,   owes 300 → net -300 (debtor)

Naive approach: 4 separate payments
Optimized:      2 payments
  Sam → Rahul : ₹300
  Aditi → Rahul : ₹100

Saved: 2 transactions ⚡
```

---

## ✨ Features

### Authentication
- ✅ Email/password signup and login
- ✅ Forgot password email reset
- ✅ Persistent login state
- ✅ Secure profile management

### Groups
- ✅ Create groups with categories (Trip, Home, Food, Work, Event, Other)
- ✅ Add members by email (searches registered users)
- ✅ Add external/non-registered members by name
- ✅ Real-time group sync

### Expenses
- ✅ 4 split modes: Equal, Percentage, Custom, Exact Amount
- ✅ 8 expense categories with emoji icons
- ✅ Who paid selector
- ✅ Notes field
- ✅ Swipe to delete
- ✅ Real-time updates

### Settlements (⭐ Showpiece)
- ✅ Debt simplification algorithm
- ✅ Transaction count comparison (naive vs optimized)
- ✅ Interactive settlement cards with "Mark Paid" 
- ✅ Spend distribution pie chart
- ✅ Balance summary table
- ✅ Copy report to clipboard
- ✅ Settlement history recorded in Firestore

### UI/UX
- ✅ Dark theme with purple gradient
- ✅ Sora font throughout
- ✅ Fluid animations via flutter_animate
- ✅ Shimmer loading states
- ✅ Empty states
- ✅ Snackbar feedback

---

## 📱 Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter (Dart) |
| State Management | StatefulWidget + StreamBuilder |
| Backend | Firebase (Cloud Firestore) |
| Auth | Firebase Authentication |
| Database | Cloud Firestore (NoSQL) |
| Charts | fl_chart |
| Animations | flutter_animate |
| Font | Google Fonts (Sora) |

---

## 🗃️ Firestore Data Structure

```
firestore/
├── users/
│   └── {uid}/
│       ├── uid, email, name, photoUrl, upiId, createdAt
│
├── groups/
│   └── {groupId}/
│       ├── name, createdBy, category
│       ├── members: [{uid, name, email}]
│       ├── totalExpenses, isSettled, createdAt
│
├── expenses/
│   └── {expenseId}/
│       ├── groupId, description, amount
│       ├── paidByUid, paidByName
│       ├── splits: [{uid, name, amount}]
│       ├── splitMethod, category, createdAt, notes
│
└── settlements/
    └── {settlementId}/
        ├── groupId, fromUid, fromName
        ├── toUid, toName, amount, settledAt
```

---

## 🎯 For Your Mini Project Presentation

**Key talking points:**

1. **Debt Simplification** — "Standard apps just track who owes what. Our app uses a greedy net-balance matching algorithm to minimize the number of payments — we proved this can save up to N-1 transactions in a group of N people."

2. **Cross-Platform** — "Built with Flutter, one codebase runs on both Android and iOS."

3. **Real-Time Sync** — "Using Firestore streams, all group members see expense updates instantly."

4. **Split Flexibility** — "Four split modes — equal, percentage, custom, and exact amount — cover all real-world scenarios."

---

*Built with Flutter + Firebase · Debt Simplification Algorithm · Real-time Sync*
