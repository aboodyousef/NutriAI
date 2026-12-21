# NutriAI

NutriAI is a Flutter nutrition journal for capturing meals, reviewing food
recognition, and keeping nutrition estimates and personal preferences together.
It combines a calm, food-first interface with Firebase-backed accounts and
owner-scoped meal records.

Nutrition values are estimates derived from user-confirmed portions and USDA
FoodData Central reference data. They are not medical advice or laboratory
measurements.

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

The scanner currently tells users that live AI nutrition analysis is not
connected in this build, and the AI assistant response provider is also
unconnected. Although meal-analysis providers and workflow code exist in source,
do not assume live analysis is available until the scanner is enabled and
end-to-end behavior is verified.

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

```text
presentation → domain ← data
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
   git clone <repository-url>
   cd NutriAi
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

### Useful checks

```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Screenshots

Application screenshots are not currently checked into this repository. Add
reviewed, current screenshots under `docs/screenshots/` and link them here when
available.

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
