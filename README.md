# 🐝 Busy Bee

**A gentle ADHD-friendly task manager that respects your brain.**

A research-backed Flutter productivity app built on the principle that ADHD users need single-task focus, kind tone, and externalized executive function — not more checkboxes and shaming notifications.

> _"No pressure. No shame. Just momentum."_

Built by **Xyrell Maralit** for Mobile Application Development (Long Quiz).

---

## How this maps to the assignment

| Task | Where to find it |
|---|---|
| **1. Login screen** | `WelcomeScreen` → `AuthChoiceScreen` → `EmailAuthScreen` with form validation, friendly error messages |
| **2. Multi-screen navigation** | Welcome → AuthChoice → Email auth → Home → Hyperfocus / Categories / Permissions / Settings → Welcome (on sign out) |
| **3. Data persistence** | `shared_preferences` stores selected theme, brightness, welcome-tutorial flag, alarm task cache. Cloud Firestore stores user, tasks, categories, and focus sessions. |
| **4. External API integration** | **Cloud Firestore** (real-time DB), **Firebase Auth** (Email/Password + Google Sign-In via Credential Manager API) |
| **5. UI/UX enhancement** | 10 custom themes, dark mode, bee bob/tilt animation on welcome, breathing bee in Hyperfocus, animated theme swatches, emoji wallpapers, responsive grid (2/3/4 cols by screen width) |
| **6. Error handling** | Friendly auth errors (`email-already-in-use`, `invalid-credential`, `network-request-failed`, etc.), permission grant flow with explanations, OEM-specific alarm guidance |
| **7. CRUD** | Tasks: add / edit (title + notes + category + alarm) / toggle done / delete (swipe + confirm). Categories: add / edit / delete with curated 8-color × 16-emoji pickers. |
| **8. Mini project** | Full app with login system, multi-screen navigation, local + cloud storage, polished theme-able UI |

---

## ⭐ Bonus features (beyond the brief)

- **🔒 Hyperfocus Lock** — full-screen single-task mode with breathing bee animation, pause/resume timer, deliberate "I did it" / "I'm stuck" exits. Every session is logged to Firestore (`startedAt`, `endedAt`, `activeDurationMs`, `outcome`) for evidence-based iteration. **No mainstream productivity app does this** — it's the thesis differentiator.
- **📚 Curated category system** — 4 sensible defaults (Work / School / Work 2 / Student Gov) seeded on first sign-in, fully customizable with curated pickers (no free-form chaos).
- **⏰ Real Android alarms** — `SCHEDULE_EXACT_ALARM` + `USE_FULL_SCREEN_INTENT` + `WAKE_LOCK` + boot-receiver, alarms reschedule across reboot.
- **🛡 Permissions UX** — explicit settings screen showing each permission's state with kind copy explaining the why (Notifications / Exact alarms / Full-screen / Battery unrestricted).
- **🎨 10 themes + dark mode** — Honey, Sage, Lavender, Coral, Sky, Rose, Mint, Peach, Ocean, Twilight. Each has its own emoji wallpaper. Persists across restarts via SharedPreferences.
- **🔍 Live search** — filter tasks by title, notes, or category in real time.
- **🌼 Welcome tutorial** — one-time onboarding bottom sheet on first sign-in (4 cards: plant a task / Hyperfocus / categories + alarms / no shame).

## ADHD design principles applied

Every UX decision passes two tests: _(1) Would a tired ADHD brain feel worse seeing this? (2) Does it actually help in real life?_

- **Short, chunked lists** (Vogel & Machizawa 2004 — visual working memory capacity)
- **Semantic color paired with icon** for accessibility (Nielsen Norman Group on cognitive disabilities)
- **Anti-shame copy** — "I'm stuck" not "Failed". Streaks pause, never reset. (Dodson 2020 on Rejection Sensitive Dysphoria)
- **Externalized time** — Hyperfocus shows live elapsed counter (Barkley, Murphy & Bush 2001 on ADHD time perception deficit)
- **Single-task focus mode** preventing app-switching (Barkley 2012 — executive function as environment shaping)

---

## Setup

### Prerequisites
- Flutter SDK ≥ 3.11
- Android Studio with Android SDK 35+ and Java 17 (bundled with Android Studio JBR)
- A Firebase project with Auth and Firestore enabled
- Android device or emulator (Android 8.0+; tested on Android 16 / OPPO Reno 12)

### Install
```bash
git clone <repo-url>
cd busy_bee
flutter pub get
```

### Firebase configuration (only if running on a fresh project)
1. Run `flutterfire configure` (or replace `lib/firebase_options.dart` manually)
2. Replace `android/app/google-services.json` with your project's file
3. Add your Android debug **SHA-1** fingerprint to Firebase → Project settings → Your apps → Android app (required for Google Sign-In). Get the fingerprint with:
   ```
   keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
   ```
4. In Firebase Console → **Authentication** → Sign-in method → enable **Email/Password** and **Google**
5. In Firebase Console → **Firestore Database** → create database (production mode), then paste these rules under the **Rules** tab:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid}/{document=**} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
     }
   }
   ```

### Run
```bash
flutter run
```

Grant permissions when prompted. First sign-in seeds 4 default categories and shows the welcome tutorial.

---

## Architecture

```
lib/
├── main.dart                              # entry, MaterialApp, AuthGate, HomeScreen
├── core/
│   ├── bee_theme.dart                     # 10 themes, dark variant, EmojiWallpaper widget
│   └── hex_color.dart                     # hex string → Color util
├── models/
│   ├── task.dart                          # Task model + Firestore mapping
│   └── category.dart                      # Category model + Firestore mapping
├── services/
│   ├── task_service.dart                  # task CRUD + alarm coordination + Riverpod providers
│   ├── category_service.dart              # category CRUD + default seeding
│   ├── focus_session_service.dart         # Hyperfocus session logging
│   ├── alarm_service.dart                 # AndroidAlarmManager wrapper + top-level callback
│   ├── notification_service.dart          # flutter_local_notifications setup, alarm channel
│   └── permissions_service.dart           # permission check + request
└── features/
    ├── alarms/alarm_ring_screen.dart      # full-screen alarm UI (snooze / done)
    ├── categories/categories_screen.dart  # category CRUD + curated picker sheet
    ├── hyperfocus/hyperfocus_screen.dart  # the differentiator
    ├── permissions/permissions_screen.dart# permissions overview screen
    └── settings/settings_screen.dart      # brightness + theme picker + account
```

**State**: Riverpod 3 (`NotifierProvider`, `StreamProvider`, `Provider`).
**Persistence**: Firestore (cloud user data) + SharedPreferences (UI prefs).
**Auth**: Firebase Auth — Email/Password + Google Sign-In (Credential Manager).

### Firestore data model
```
/users/{uid}
  /tasks/{taskId}        title, description?, done, createdAt, completedAt?,
                          categoryId/Name/Color/Icon (denormalized for list render),
                          alarmAt?, alarmId?
  /categories/{catId}    name, color (hex), icon (emoji), order, isDefault, createdAt
  /focus_sessions/{id}   taskId, taskTitle, categoryId/Name?, startedAt, endedAt,
                          activeDurationMs, outcome ('completed'|'stuck')
```

---

## Known limitations

- **Alarms on aggressive OEMs (Xiaomi MIUI / OPPO ColorOS / Samsung OneUI)**: AlarmManager may be killed in deep sleep / battery saver. Workaround: lock the app in recents and grant **unrestricted battery + autostart** (the Permissions screen guides users). Production fix would be a foreground service.
- **Dark mode**: scaffold + accents flip but custom card surfaces remain light by design. Full dark refactor is post-submission work.
- **Category deletion preserves task labels** — by design, since denormalized fields persist on the task doc. Task simply detaches from the category.

## Tech stack
Flutter + Dart 3.11 · Firebase (Core / Auth / Firestore) · Riverpod 3 · `android_alarm_manager_plus` · `flutter_local_notifications` · `permission_handler` · `timezone` · `google_sign_in` 7.x · `shared_preferences`

## Research references
See `../busy_bee_research_notes.md` for the ADHD literature framework supporting Hyperfocus Lock, externalized time, and anti-shame copy (Barkley, Hupfeld, Eagle CHI 2023, Kollins Lancet Digital Health, Sonne CHI 2016, etc.).
