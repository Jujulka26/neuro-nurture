<div align="center">

# NeuroNurture

**Learning games for children aged 5 to 8, with a progress dashboard for parents**

<p>
  <a href="https://github.com/Jujulka26/neuro-nurture/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/Jujulka26/neuro-nurture/ci.yml?branch=main&style=flat-square&label=CI"></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Dart 3.8+" src="https://img.shields.io/badge/Dart%203.8%2B-0175C2?style=flat-square&logo=dart&logoColor=white">
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-DD2C00?style=flat-square&logo=firebase&logoColor=white">
  <img alt="Android and iOS" src="https://img.shields.io/badge/Android%20and%20iOS-455A64?style=flat-square&logo=&logoColor=white">
</p>

<p>
  <a href="#games">Games</a> ·
  <a href="#for-parents">For parents</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#tests">Tests</a>
</p>

</div>


<p align="center">
  <img src="docs/start.png" alt="Start screen" width="49%">
  <img src="docs/games.png" alt="Choose a game" width="49%">
</p>

## Games

| Group the Shapes | Colour Match | Sort the Numbers |
|---|---|---|
| ![Shape game](docs/shapes.png) | ![Colour game](docs/colours.png) | ![Number game](docs/numbers.png) |
| Drag each shape to its outline. Trains categorization and visual processing. | Tap everything in the spoken colour. Trains color recognition and attention. | Put numbers in order, first small to large, then large to small. Trains sequencing and working memory. |

The colour and number games get harder step by step, with spoken instructions. All games have music and sound effects. Music and sounds can be turned off separately.

## For parents

![Dashboard with a chart of the last scores](docs/dashboard.png)

- **Progress:** games played, average, best and last score for each game, with a chart of the last 10
- **Private:** the dashboard opens with a 4-digit PIN. A forgotten PIN can be reset with the account password
- **Your data only:** [Firestore rules](firestore.rules) let every parent read and change only their own data
- **Works offline:** scores played without internet are kept on the device and sent later

## How it works

```mermaid
flowchart LR
    games["Three games"] -- "score" --> service["Firestore service"]
    service --> cache["Device storage"] -- "when online" --> rules{"Firestore rules"}
    rules --> db[("Cloud Firestore")]
    db --> dash["Parent dashboard"]
    pin["4-digit PIN"] --> dash
    auth["Firebase Authentication"] --> rules
```

| Part | Tools |
|---|---|
| App | Flutter, Dart |
| Login and data | Firebase Authentication, Cloud Firestore |
| Charts | fl_chart |
| Animations and audio | lottie, audioplayers |

## Getting started

You need [Flutter](https://docs.flutter.dev/get-started/install) (tested with 3.44) and a free Firebase project.

```bash
git clone https://github.com/Jujulka26/neuro-nurture.git
cd neuro-nurture
flutter pub get
```

**Connect Firebase**

1. Go to the [Firebase Console](https://console.firebase.google.com/) and create a new project.
2. **Android**: Add an Android app, download `google-services.json`, and place it in `android/app/`.
3. **iOS** *(optional)*: Add an iOS app, download `GoogleService-Info.plist`, and place it in `ios/Runner/`.
4. In **Authentication → Sign-in method**, enable **Email/Password**.
5. In **Firestore Database**, click **Create database** (production mode), then paste [`firestore.rules`](firestore.rules) into the **Rules** tab and publish it. Test mode would let anyone read the data.

**Run it**

```bash
flutter run
```

## Tests

```bash
flutter test
```

The tests play all three games from start to end, check the login, the PIN and the dashboard, and open every screen on small and large sizes. They use a pretend Firebase, so no Firebase project is needed.

## Project structure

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

## Credits

All background music is royalty-free and sourced from [freetouse.com](https://freetouse.com/music) by **Piki**.

| Track | Artist |
|---|---|
| Healing Spell | Piki |
| Kitty | Piki |
| Happy Walking | Piki |

## License

This project is for educational and non-commercial use. See individual asset licenses for audio and animation files.
