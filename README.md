<div align="center">

# NeuroNurture

**An educational mobile game for young learners, aged 5–8**

*Built with Flutter · Powered by Firebase*

</div>

---

NeuroNurture is an interactive learning app that makes early childhood education fun through colorful games focused on shapes, colors, and numbers. A built-in parental dashboard lets guardians monitor skill progress and game activity — all behind a 4-digit PIN.

---

## Features

**Three educational mini-games**
- **Group the Shapes** — Drag-and-drop game where children sort shapes into matching outlines, building spatial reasoning and categorization skills.
- **Colour Match** — Color identification challenge that trains visual perception and attention.
- **Sort the Numbers** — Number sequencing game that alternates between ascending and descending order to develop working memory and numeracy.

**Parental controls & progress tracking**
- Dashboard behind a PIN that parents set on first login. A forgotten PIN is replaced with the account password.
- Every parent can read and change only their own data (`firestore.rules`)
- Scores played without internet are kept on the device and sent later
- Game scores saved to Firestore with timestamps
- Visual analytics charts (`fl_chart`) showing skill development over time

**Immersive audio**
- Per-screen background music with smooth fade-in/fade-out transitions
- Sound effects for clicks, correct answers, wrong attempts, and game-over events
- In-app toggle to mute music and sound effects independently

**Smooth experience**
- Landscape-only layout optimized for tablets and phones
- Lottie-animated loading screens
- Persistent login — children resume right where they left off

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI Framework | Flutter 3.8+ (Dart) |
| Authentication | Firebase Authentication (email/password) |
| Database | Cloud Firestore |
| Audio | `audioplayers` v6.6.0 |
| Animations | `lottie` v3.3.3 |
| Charts | `fl_chart` v1.2.0 |
| Local Storage | `shared_preferences` v2.0.15 |

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.8.0 or higher)
- A Firebase project (free tier is sufficient)
- An Android or iOS device / emulator

### 1 — Clone the repository

```bash
git clone https://github.com/Jujulka26/neuro-nurture.git
cd neuro-nurture
```

### 2 — Install dependencies

```bash
flutter pub get
```

### 3 — Set up Firebase

1. Go to the [Firebase Console](https://console.firebase.google.com/) and create a new project.
2. **Android**: Add an Android app, download `google-services.json`, and place it in `android/app/`.
3. **iOS** *(optional)*: Add an iOS app, download `GoogleService-Info.plist`, and place it in `ios/Runner/`.
4. In **Authentication → Sign-in method**, enable **Email/Password**.
5. In **Firestore Database**, click **Create database** (production mode), then paste [`firestore.rules`](firestore.rules) into the **Rules** tab and publish it. Test mode would let anyone read the data.

### 4 — Run the app

```bash
flutter run
```

The app turns to landscape by itself.

### 5 — Run the tests

```bash
flutter test
```

The tests play all three games from start to end, check the login, the PIN and the dashboard, and open every screen on small and large sizes. They use a pretend Firebase, so no Firebase project is needed.

---

## Project Structure

```
lib/
├── main.dart                  # Entry point & login state
├── pages/
│   ├── login_page.dart        # Sign-in screen
│   ├── signup_page.dart       # Registration + PIN setup
│   ├── start_page.dart        # Splash / welcome screen
│   ├── main_page.dart         # Game selection menu
│   ├── game_page.dart         # Game router
│   ├── dashboard_page.dart    # Parental progress dashboard
│   └── loading_screen.dart    # Lottie loading screen
├── games/
│   ├── matching_shape.dart    # Group the Shapes game
│   ├── matching_colour.dart   # Colour Match game
│   └── sorting_number.dart    # Sort the Numbers game
├── controllers/
│   ├── music_controller.dart  # Background music (singleton)
│   └── sound_controller.dart  # SFX & voiceovers (singleton)
├── services/
│   ├── backend.dart           # Firebase access (replaced in tests)
│   ├── firestore_service.dart # Saves game scores
│   └── pin_service.dart       # Reads and saves the parental PIN
├── widgets/
│   └── settings_popup.dart    # Audio settings popup
└── utils/
    └── pin_dialog_utils.dart  # Parental PIN dialogs
test/app_test.dart             # Tests
firestore.rules                # Who may read and change what
```

---

## How to Play

1. **Sign up or log in** — On first login, set a 4-digit parental PIN.
2. **Main menu** — Tap **Play** on the start screen to reach the game selection.
3. **Pick a game** — Choose *Group the Shapes*, *Colour Match*, or *Sort the Numbers*.
4. **Dashboard** — Access from the main menu and enter your PIN to view your child's progress charts and score history.
5. **Settings** — Tap the settings icon to toggle music/sound or log out.

---

## Music Credits

All background music is royalty-free and sourced from [freetouse.com](https://freetouse.com/music) by **Piki**.

| Track | Artist |
|---|---|
| Healing Spell | Piki |
| Kitty | Piki |
| Happy Walking | Piki |

---

## License

This project is for educational and non-commercial use. See individual asset licenses for audio and animation files.
