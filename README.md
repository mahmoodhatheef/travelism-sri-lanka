# Travelism – Sri Lanka

**Your Budget. Your Journey. Your Sri Lanka.**

An offline-first Android travel planner for Sri Lanka, built with Flutter
and Firebase.

| | |
|---|---|
| Owner | Atheef |
| Android package | `com.atheef.travelism` |
| Platform | Android 6.0 (API 23) and newer |
| Backend | Firebase Authentication + Cloud Firestore (REST API) |

> **New here?** Read **[CLIENT_HANDOVER.md](CLIENT_HANDOVER.md)** first, then
> follow **[FIREBASE_SETUP.md](FIREBASE_SETUP.md)** to connect your own
> Firebase project. The app does not run until that is done.

---

## 1. Introduction
Most travel apps only list places. Travelism helps people **plan an
affordable Sri Lankan trip around the money they actually have**. It
estimates the costs, builds a day-by-day itinerary with rainy-day options,
tracks real spending, and keeps essential travel information available
without internet.

**Main unique feature:** Smart Budget-Based & Weather-Aware Sri Lanka Trip Planner.

## 2. Objectives
- Plan trips that fit a budget, with clear estimates and cheaper alternatives.
- Manage trips and expenses with full CRUD backed by Firebase.
- Work offline-first: SQLite on the phone, synchronised with Cloud Firestore.
- Promote culturally aware, responsible travel.
- Stay simple: **five main screens** plus Sign In and Sign Up.

## 3. Screens and features
| # | Screen | What it contains |
|---|---|---|
| – | Sign In / Sign Up | Firebase email/password authentication, validation, password reset |
| 1 | **Home** | Welcome, search, featured, popular, hidden-gems preview, planner shortcut, recent trips, travel tips, offline/sync status, quick shortcuts |
| 2 | **Explore** | Tabs: **Destinations** (search + category filters + favourites), **Hidden Gems**, **Rainy Day** alternatives. Destination details open in a bottom sheet |
| 3 | **Plan** | Smart Budget-Based & Weather-Aware Trip Planner: form, estimates, itinerary, suggestions, recommendations and "Save trip", all on one screen |
| 4 | **My Trips** | Tabs: **Trips** (trip sheet: view itinerary, edit, re-plan, change status, delete) and **Expenses** (add/edit/delete in a bottom sheet, totals, remaining budget, planned vs actual) |
| 5 | **Profile** | Tabs: **Account** (details, edit profile sheet, preferences, sync, about, logout), **Favourites**, **Culture** guide, **Offline** guide |

There are no extra full-page screens: details and forms use **bottom sheets**
(`lib/presentation/sheets/`) and **internal tabs**. A short splash/loading
screen is shown at start-up.

### Unique features
1. **Smart Budget-Based Trip Planner.** Inputs: start city, destination,
   dates/duration, budget (LKR), travellers, travel style, accommodation and
   transport, plus an "Expect rain" switch. Output: transport, accommodation,
   food, activities and other costs; total; remaining budget; cost per person
   and per day; itinerary; cheaper alternatives when over budget; other
   destinations that fit the budget.
2. **Affordable Hidden Gems.** Six lesser-known places with location,
   description, estimated daily cost, best time, tips and photo.
3. **Rainy-Day Alternative Planner.** The user selects rainy conditions
   (no fake live weather). Shows museums, cultural sites, indoor activities,
   nearby alternatives and safety advice. The planner's "Expect rain" option
   puts indoor activities first in the itinerary.
4. **Local Culture & Offline Travel Guide.** 13 Sinhala/Tamil/English
   phrases, customs, food, places of worship, responsible tourism, travel
   advice and emergency numbers, bundled for offline use.

### How the planner calculates (no live prices, no AI)
Rules in `lib/services/trip_planner_engine.dart`, using the curated guide in
`assets/data/destinations.json` (approximate 2026 LKR figures):
- Road distance = straight-line distance × 1.35.
- Return travel: bus/train LKR 5/km per person; taxi LKR 110/km per vehicle;
  car with driver LKR 130/km per vehicle + LKR 3,000/day (4 seats per vehicle).
- Accommodation = nightly rate × travellers × nights.
- Food and activities follow the travel style (budget / mid / luxury tier).
- Other = 10% contingency.

## 4. Technology stack
| Package | Purpose |
|---|---|
| Flutter 3.41 / Dart 3.11 | UI framework (Material 3) |
| `firebase_core`, `firebase_auth` | Authentication and ID tokens |
| `http` | Cloud Firestore **REST API** (GET / POST / PATCH / DELETE) |
| `sqflite`, `path` | Offline storage (SQLite) |
| `provider` | State management |
| `connectivity_plus` | Online/offline detection |
| `uuid` | Record IDs created on the phone |
| `intl` | Number and date formatting |

## 5. Architecture
```
Screens, tabs, sheets, widgets      lib/presentation/
        │ watch / read
Providers (state)                    lib/providers/
        │
Repositories & services              lib/data/repositories/, lib/services/
        │
SQLite (local)  +  Firestore REST & Firebase Auth (remote)
```
- Screens never call Firebase or SQLite directly.
- `NavigationProvider` switches the five main screens and their internal
  tabs, and passes requests between them (e.g. "Plan a trip here",
  "Re-plan", "Manage expenses").

## 6. Folder structure
```
lib/
  main.dart, app.dart          start-up, provider wiring
  core/                        theme, constants, validators, formatters, errors
  data/models/                 Destination, Trip, Expense, UserProfile, TripPlan...
  data/local/                  SQLite database + sync queue
  data/remote/                 AuthService, Firestore REST client + codec
  data/repositories/           trips, expenses, favourites, profile, guides
  services/                    TripPlannerEngine, SyncService, ConnectivityService
  providers/                   app state (Provider)
  presentation/screens/        auth, splash, shell + the 5 main screens and their tabs
  presentation/sheets/         bottom sheets (destination, trip, forms)
  presentation/widgets/        reusable custom components
assets/                        destination guide, culture guide, fonts, photos
test/                          unit and widget tests
tools/                         photo download script
docs/                          checklist, test cases, Android setup
firestore.rules                Firestore security rules
firebase.json                  Firebase CLI config (rules deploy)
FIREBASE_SETUP.md              Firebase + build guide for your own project
CLIENT_HANDOVER.md             ownership, configuration and handover notes
```

**Custom components:** `TravelNavBar`, `BudgetRing` (CustomPainter),
`BudgetSummaryCard`, `DestinationCard`, `TripCard`, `CostEstimateTable`,
`ConnectionStatusChip`, `SyncStatusCard`, `FavouriteButton`, `ItineraryList`,
`PhraseCard`, `AppTextField`, `PrimaryButton`, state views.

## 7. Firebase configuration
The app connects to **your own** Firebase project. Full steps:
**[FIREBASE_SETUP.md](FIREBASE_SETUP.md)**. In short:

1. Create a Firebase project; enable **Authentication → Email/Password**.
2. Create the **Firestore `(default)` database** (production mode).
3. Generate the configuration (replace `YOUR_PROJECT_ID`):
   `flutterfire configure --project=YOUR_PROJECT_ID --platforms=android --android-package-name=com.atheef.travelism`
   This creates `lib/firebase_options.dart` (replacing the placeholder) and
   `android/app/google-services.json`.
4. Deploy the security rules:
   `firebase deploy --only firestore:rules --project YOUR_PROJECT_ID`

Firebase services used: Authentication and Cloud Firestore only.

| Firestore path | Data |
|---|---|
| `users/{uid}` | profile and preferences |
| `users/{uid}/trips/{tripId}` | trips (budget, estimate, itinerary, status, expectRain...) |
| `users/{uid}/expenses/{expenseId}` | expenses linked by `tripId` |
| `users/{uid}/favourites/{destinationId}` | favourite destinations |

REST calls use `Authorization: Bearer` with the Firebase ID token:
GET (read/list), POST `?documentId=` (create), PATCH (update), DELETE.

## 8. Offline storage and synchronisation
- SQLite tables: `trips`, `expenses`, `favourites`, `profiles`, `sync_queue`.
- Every change is saved locally and added to `sync_queue` in one transaction.
- Sync runs on sign-in, when the connection returns, after each change
  (if online) and with "Sync now".
- Push: create → POST (409 → PATCH), update → compare `updatedAt` then PATCH,
  delete → DELETE. Pull: merge new, changed and deleted server records.
- No duplicates: one queue row per record, phone-generated UUIDs.
- Conflicts: last write wins (`updatedAt`). Failed items can be retried.
- Works offline: guides, planner, trips, expenses, favourites.
  Needs internet: sign in/up, password reset, uploading/downloading changes.

## 9. Getting started (Windows)
Requirements: Flutter 3.41.x, Android Studio (Android SDK), Node.js LTS,
Firebase CLI and FlutterFire CLI – install commands in
[FIREBASE_SETUP.md](FIREBASE_SETUP.md) steps 1–4.

```powershell
cd <project folder>
flutter pub get
flutterfire configure --project=YOUR_PROJECT_ID --platforms=android --android-package-name=com.atheef.travelism
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
```

## 10. Running and building
```powershell
flutter devices
flutter run -d <device-id>
flutter build apk --release    # build\app\outputs\flutter-apk\app-release.apk
```
Release builds are signed with your own key when `android\key.properties`
exists (see FIREBASE_SETUP.md steps 16–17); otherwise with the debug key.

## 11. Testing
```powershell
flutter analyze
flutter test
```
86 automated tests: validators, planner calculations, rain plans,
recommendations and suggestions, navigation and Android back button,
expenses, model JSON, Firestore encoding, sync-queue merging, conflict rule,
data files, splash layout and custom widgets. They run without Firebase.
Manual device tests: `docs/TEST_CASES.md`.

## 12. Known limitations
- The app needs your Firebase configuration before it can run
  (`lib/firebase_options.dart` is a placeholder in the handover copy).
- Costs are curated estimates, not live prices; no AI is used.
- No live weather API; rainy conditions are selected by the user.
- The destination guide is bundled with the app; Firestore stores user data.
- Conflict handling is record-level last-write-wins.
- The internal Dart package name is `travelmate` (used only in import lines);
  the Android application ID is `com.atheef.travelism`.
