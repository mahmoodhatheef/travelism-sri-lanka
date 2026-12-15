# Manual test cases – Travelism (run on the Android phone)

Fill in **Actual Result** and **Status** during testing and keep a
screenshot of each as evidence. Results are intentionally blank.

| ID | Scenario | Steps / input | Expected result | Actual | Status |
|---|---|---|---|---|---|
| TC01 | Sign Up validation | Empty fields; password `abc`; mismatched confirm | Field errors, no account | | |
| TC02 | Sign Up / Sign In | Valid details, password `ella2026` | Home shows "Ayubowan, <name>"; user in Firebase Authentication | | |
| TC03 | Wrong password | Sign in with wrong password | "Incorrect email or password." | | |
| TC04 | Five-tab navigation + Back | Tap Home → Explore → Plan → My Trips, then press Android Back repeatedly | Each screen opens; Back returns My Trips → Plan → Explore → Home; Back on Home closes the app | | |
| TC05 | Explore search/filter | Destinations tab: search `ella`, chips, search `xyz` | Results filter; empty state with Clear filters | | |
| TC06 | Destination sheet + favourite | Tap a card; switch cost tiers; tap heart | Sheet opens; costs change; "Saved to favourites" | | |
| TC07 | Hidden Gems & Rainy Day tabs | Explore → Hidden Gems; Rainy Day: choose Kandy, toggle rain | Gems listed; indoor options, nearby places, advice | | |
| TC08 | Planner within budget | Colombo→Ella, 3 days, 2 people, LKR 250,000, Balanced, Mid-range, Bus & train | "Within budget", breakdown, per person/day, itinerary, "Other places within your budget" | | |
| TC09 | Planner over budget | LKR 60,000, Comfort, Luxury, Car with driver | "Over budget" + suggestions; Apply regenerates | | |
| TC10 | Weather-aware plan | Turn on "Expect rain", regenerate (4 days) | Day 2+ start with "Morning (indoor)" | | |
| TC11 | Save trip (Create) | Save plan as "Ella weekend" | Opens My Trips + trip sheet; document in Firestore `trips` | | |
| TC12 | Trip update | Trip sheet: change status; Edit (name, budget); Re-plan → Update trip | Changes shown and in Firestore | | |
| TC13 | Expense CRUD | My Trips → Expenses: add Food 2,500; edit to 3,000; delete | Totals and planned vs actual update; Firestore `expenses` updated | | |
| TC14 | Delete trip | Trip sheet → delete → confirm | Trip and its expenses removed locally and in Firestore | | |
| TC15 | Favourites | Profile → Favourites: open, remove | List updates; Firestore `favourites` updated | | |
| TC16 | Culture & Offline guide | Profile → Culture (phrases), Offline | Sinhala/Tamil text shows; saved data listed | | |
| TC17 | Offline + sync | Aeroplane mode on → add expense → chip "Offline · 1 pending" → aeroplane off | Works offline; syncs and appears in Firestore | | |
| TC18 | Edit profile | Profile → Account → Edit profile: home city Kandy | Saved; planner starts from Kandy | | |
| TC19 | Logout | Profile → Account → Log out | Returns to Sign In | | |
