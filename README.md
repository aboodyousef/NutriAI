# NutriAI

<p align="center">
  <img src="assets/social-preview.png" alt="NutriAI brand cover: Flutter nutrition journal with meal capture, review, and nutrition estimates" width="100%">
</p>

![Flutter](https://img.shields.io/badge/Flutter-mobile-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.8.1%2B-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-source%20integration-FFCA28?logo=firebase&logoColor=black)
[![Flutter CI](https://github.com/aboodyousef/NutriAI/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/aboodyousef/NutriAI/actions/workflows/flutter-ci.yml)

[Portfolio website](https://aboodyousef.github.io/) ·
[GitHub profile](https://github.com/aboodyousef) ·
[Architecture](docs/ARCHITECTURE.md) ·
[Setup](docs/FIREBASE_SETUP.md) ·
[CI](https://github.com/aboodyousef/NutriAI/actions)

NutriAI is a Flutter nutrition journal for capturing meals, reviewing food
recognition, and keeping nutrition estimates and personal preferences together.
It combines a calm, food-first interface with Firebase-backed accounts and
owner-scoped meal records.

Nutrition values are estimates derived from user-confirmed portions and USDA
FoodData Central reference data. They are not medical advice or laboratory
measurements.

## Current availability

The repository contains source implementations for meal capture, review,
nutrition estimation, and Firebase-backed persistence. The live scanner AI
analysis and AI assistant provider are **not connected or verified in this
build**. Provider code in the repository should not be treated as evidence of a
working live service.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Project status](docs/PROJECT_STATUS.md)
- [Development roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Firebase setup](docs/FIREBASE_SETUP.md)

## Key features

- Email/password registration, sign-in, password reset, and guest access.
- Camera and gallery meal capture with local image validation.
- Source implementations for Gemini food recognition, editable food and
  portion review, and USDA food matching.
- Explicit confirmation before a meal is saved with nutrition values; pending
  photo records remain available when analysis is incomplete.
- Firebase Storage image uploads and Firestore account, preference, and meal
  persistence with owner-scoped security rules.
- Daily dashboard, nutrition summaries, date-based meal history, and profile
  preferences and targets.
- Secure device storage for provider keys, with build-time defines as a
  development fallback.

## Repository visuals

`assets/social-preview.png` is a brand-only cover built from the existing
NutriAI launcher artwork; it does not depict an application screen. Select it
under the repository’s **Settings → Social preview** to use it for link cards.

## Technology stack

- **Flutter / Dart** — Android mobile application.
- **GetX** — state management, dependency injection, and navigation.
- **Firebase** — Core, Authentication, Cloud Firestore, and Storage.
- **Hive CE** — local app settings and food-reference cache.
- **Camera / image_picker** — meal photo capture and selection.
- **Dio** — shared JSON HTTP transport.
- **flutter_secure_storage** — device-side provider-key storage.
- **Gemini** — food recognition; **USDA FoodData Central** — nutrient reference
  data.

## Architecture

The codebase uses feature-first Clean Architecture where it provides a useful
boundary:

```mermaid
flowchart LR
  App[App composition] --> UI[Feature views, bindings, GetX controllers]
  UI --> Domain[Entities, use cases, repository contracts]
  Data[Repositories, mappers, caches] -. implements .-> Domain
  Providers[Provider adapters] -. implements .-> Domain
  Data --> Core[Firebase, networking, secure storage]
  Providers --> External[Gemini and USDA APIs]
```

- `presentation` contains GetX controllers, bindings, views, and feature UI.
- `domain` contains entities, repository contracts, and nutrition logic.
- `data` contains Firebase and external-provider implementations, mappers, and
  caches.
- `app` composes startup, routes, and dependencies.
- `core` contains Firebase, networking, secure storage, media, and local storage
  infrastructure.
- `shared` contains the design system, routing constants, and reusable widgets.

Not every feature has all three layers; empty or pass-through layers are
avoided.

The diagram describes source boundaries, not a claim that live Firebase or AI
services are connected. The scanner and AI assistant status is documented below
and in [Project status](docs/PROJECT_STATUS.md).

## Project structure

```text
lib/
├── app/                   # Root app, route table, and dependency composition
├── core/                  # Firebase, network, security, media, and storage
├── features/
│   ├── ai_assistant/
│   ├── auth/
│   ├── home/
│   ├── meal_analysis/
│   ├── meal_history/
│   ├── onboarding/
│   ├── profile/
│   ├── scanner/
│   └── splash/
├── shared/                # Routing, theme, and reusable presentation widgets
├── firebase_options.dart  # FlutterFire client configuration
└── main.dart
android/
├── app/google-services.json
└── app/src/main/res/      # Android launcher and launch-screen assets
assets/
├── branding/
└── images/
docs/
test/
```

## Installation and configuration

### Requirements

- Flutter stable with a Dart SDK satisfying `pubspec.yaml`'s `^3.8.1` constraint.
- Android SDK and a supported JDK/Android toolchain.
- A Firebase project for authentication, Firestore, and Storage.

### Set up the app

1. Clone the repository and install dependencies:

   ```bash
   git clone https://github.com/aboodyousef/NutriAI.git
   cd NutriAI
   flutter pub get
   ```

2. Register an Android app in Firebase using the application ID configured in
   `android/app/build.gradle.kts`. Enable Email/Password Authentication, create
   Firestore and Storage, and provide the Android Firebase client configuration
   at `android/app/google-services.json`.

3. Generate FlutterFire options for your project and Android platform:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android
   ```

   This updates `lib/firebase_options.dart` and the native Firebase
   configuration. The included Firebase files are client configuration, not
   service-account credentials; replace them with your own project settings
   when creating a separate deployment.

4. Review and deploy the included Firestore rules, Firestore indexes, and
   Storage rules to the Firebase project. Firebase CLI deployment also requires
   an authenticated CLI session and the correct project selection:

   ```bash
   firebase login
   firebase deploy --only firestore:rules,firestore:indexes,storage \
     --project <your-firebase-project-id>
   ```

5. The source-level meal-analysis integration uses external provider keys.
   For development testing, keys can be provided with placeholders:

   ```bash
   flutter run --dart-define=GEMINI_API_KEY=YOUR_GEMINI_KEY --dart-define=USDA_API_KEY=YOUR_USDA_KEY
   ```

   Do not replace the placeholders with real keys in committed files or shell
   scripts. Build-time defines are embedded in the app and can be extracted;
   use restricted development keys and quotas, or a trusted backend proxy for
   production. The app has no UI for entering or rotating these keys. The
   implementation also supports device secure storage. Supplying keys does not
   change the current scanner's "not connected" disclosure; live analysis
   remains unverified/unavailable in the presented build.

6. Run the app:

   ```bash
   flutter run
   ```

### Quality checks

```bash
flutter analyze
flutter test
flutter build bundle --release --target-platform android-arm64
```

The GitHub Actions workflow runs analysis and tests with a temporary,
compile-only Firebase options stub because environment-specific
`lib/firebase_options.dart` is intentionally ignored. Its bundle build validates
Dart compilation and assets; it does **not** validate Android Gradle packaging,
Firebase configuration, live services, or production deployment. For a local
Android build, generate Firebase options and provide your own Android client
configuration as described above.

## Screenshots

No reviewed, current application screenshots are checked into this repository.
Screenshots should only be added after capturing and reviewing the actual
application; no mockups are presented as runtime screens.

## Known limitations

- Firebase configuration is Android-only; other platforms are not set up.
- The scanner currently discloses that live AI nutrition analysis is not
  connected. Gemini/USDA provider code exists, but live end-to-end behavior
  remains unverified; provider keys are not included.
- The AI assistant backend is not connected.
- Firebase Console setup, deployed rules/indexes, API restrictions, and
  production quotas must be verified for the deployment project.
- Build-time provider keys can be extracted from a distributed mobile app.
- No in-app notification delivery, localization, or account deletion flow is
  implemented.
