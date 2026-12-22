# NutriAI — Architecture

**Snapshot:** 19 November 2026  
**Scope:** current implementation only; this document describes the repository after Phase 1, Phase 2, and Phase 3 Stage 1 source changes, not intended future architecture  
**Verification:** source inspection only; no runtime/build/test execution was performed. **Do not claim runtime verification.**

---

## 1. Architecture Summary

NutriAI uses a **feature-first Flutter architecture** with GetX for state management, dependency injection, and navigation. Data-backed features follow a pragmatic Clean Architecture split:

```text
presentation → domain ← data
```

- `domain` owns entities, enums, repository contracts, service logic, and domain exceptions.
- `data` owns provider/repository implementations, caches, mappers, and validation over core services.
- `presentation` owns GetX controllers, bindings, views, models, and widgets.
- `app` owns bootstrap composition, routes, startup policy, and theme.
- `core` owns Firebase infrastructure, networking, secure key access, image-format detection, local settings storage, and shared widgets.

Current characteristics:

- **Auth/session identity:** app-wide `AuthController` owns session state and read-first `users/{uid}` account-profile reconciliation.
- **Profile preferences:** UID-scoped Firestore root fields on `users/{uid}`; `ProfileController` is app-wide and loads on cold start/auth change.
- **Meal persistence:** `users/{uid}/meals/{mealId}` via `MealRepositoryImpl`; Home and Meal History consume real day streams and summaries.
- **Meal analysis:** provider-independent recognition over an authenticated, validated image; USDA FoodData Central supplies reference nutrients; a standalone calculator produces estimates; explicit confirmation is required before a confirmed save.
- **Image storage:** Firebase Storage objects under `meal_images/{uid}/{timestamp}_{uuid}.{ext}`, with owner-only rules in `storage.rules`.
- **AI Assistant:** remains an unconnected placeholder.
- **UI/Firebase separation:** widgets and controllers do not import Firestore directly; persistence goes through core services, mappers, and repositories.

### Source dependency overview

```mermaid
flowchart LR
  App[App composition] --> UI[Feature views, bindings, GetX controllers]
  UI --> Domain[Entities, use cases, repository contracts]
  Data[Repositories, mappers, caches] -. implements .-> Domain
  Providers[Recognition and reference-data adapters] -. implements .-> Domain
  Data --> Core[Firebase services, networking, secure storage]
  Providers --> External[Gemini and USDA APIs]
```

This diagram summarizes the source dependency boundaries. It does not imply
that Firebase deployment or live Gemini/USDA behavior has been verified.

---

## 2. Folder Responsibilities

```text
lib/
├── main.dart
├── main_home_preview.dart
├── firebase_options.dart
├── app/
│   ├── app.dart
│   ├── bindings/initial_binding.dart
│   ├── routing/startup_route_policy.dart
│   ├── routes/{app_routes,app_pages}.dart
│   └── theme/{app_colors,app_text_styles,app_theme}.dart
├── core/
│   ├── firebase/                    Auth/Firestore services, bindings, models, exceptions
│   ├── network/
│   │   ├── json_http_client.dart    Dio-backed JSON transport + retry policy
│   │   └── network_bindings.dart    Shared transport registration
│   ├── security/
│   │   ├── api_key_store.dart       Secure storage + --dart-define fallback
│   │   └── security_bindings.dart   Shared key-store registration
│   ├── media/image_format.dart      Magic-byte image detection
│   ├── storage/app_settings_store.dart
│   └── widgets/                     Shared design-system widgets
└── features/
    ├── auth/                        data/domain/presentation (auth + users/{uid} identity)
    ├── onboarding/                  data/domain/presentation (local completion)
    ├── splash/                      presentation + startup routing
    ├── home/                        presentation + remaining-target entity; consumes profile + meals
    ├── scanner/                     data/domain/presentation (camera/gallery capture)
    ├── meal_analysis/               recognition, USDA, storage, nutrition engine, review UI
    ├── meal_history/                meal domain/persistence/history + food item entity
    ├── ai_assistant/                data/domain/presentation (UI + placeholder repository)
    └── profile/                     data/domain/presentation (UID-scoped preferences)
```

Meal Analysis internals:

```text
meal_analysis/
├── data/
│   ├── repositories/firebase_meal_image_storage.dart
│   └── services/
│       ├── food_reference_cache.dart
│       ├── gemini_food_recognition_provider.dart
│       ├── meal_image_validator.dart
│       └── usda_food_data_central_repository.dart
├── domain/
│   ├── entities/                    recognition/USDA/nutrition/image/analysis entities
│   ├── exceptions/                  typed recognition and reference failures
│   ├── repositories/                provider, reference, storage, validator contracts
│   └── services/                    food matcher, serving converter, nutrition calculator
└── presentation/
    ├── bindings/controllers/models
    └── views/widgets                review, status, nutrition, editor, match, save bar
```

---

## 3. Application Composition and Startup

### Startup flow

```text
main()
  ├─ WidgetsFlutterBinding.ensureInitialized()
  ├─ Firebase.initializeApp(DefaultFirebaseOptions.currentPlatform)
  ├─ HiveAppSettingsStore.open() (initializes Hive; fallback: InMemoryAppSettingsStore)
  └─ runApp(App(settingsStore))
       └─ GetMaterialApp
            ├─ initialRoute: /splash
            ├─ InitialBinding(settingsStore)
            │    ├─ AppSettingsStore registration
            │    ├─ OnboardingBinding.registerOnboardingDependencies()
            │    ├─ FirebaseBindings.register()
            │    ├─ CoreNetworkBindings.register()
            │    ├─ CoreSecurityBindings.register()
            │    ├─ AuthBinding.registerAuthDependencies()
            │    ├─ MealHistoryBinding.registerMealDependencies()
            │    └─ ProfileBinding.registerProfileDependencies(eager: true)
            └─ AppPages.pages
```

- `FirebaseBindings.register()` registers permanent `FirebaseAuthService` and `FirestoreService`.
- `CoreNetworkBindings.register()` registers a singleton `DioJsonHttpClient` with no logging interceptor.
- `CoreSecurityBindings.register()` registers a `FallbackApiKeyStore` over encrypted device storage and `--dart-define` values.
- `MealHistoryBinding.registerMealDependencies()` registers the shared repository plus get/create/update/delete/watch use cases.
- `MealAnalysisBinding` additionally registers the reference cache, Gemini provider, USDA repository, Storage implementation, image validator, and analysis controller.

### Startup routing

`SplashController` keeps the splash visible for a minimum window while it:

1. Reads onboarding completion via `GetOnboardingCompletedUseCase`.
2. Waits, with a bounded timeout, for initial auth/session readiness.
3. Applies `StartupRoutePolicy` to choose Onboarding, Auth, or Home.
4. Replaces Splash with `Get.offNamed`.

Onboarding completion is local (Hive with in-memory fallback).

---

## 4. Dependency Flow and Feature Boundaries

### Standard flow

```text
View / Widget
  → Controller (GetX)
  → Use Case(s) / Domain Service(s)
  → Domain Repository Contract
  → Data Repository Implementation / Provider / Mapper
  → Core Service / SDK / External API
```

### Feature dependency matrix

| Feature | Presentation dependencies | Domain contract(s) | Data implementation(s) |
|---|---|---|---|
| Auth | auth use cases, app-wide session state | `AuthRepository` | `AuthRepositoryImpl` → `FirebaseAuthService`, `FirestoreService`, account mapper |
| Onboarding | get/complete onboarding use cases | `OnboardingRepository` | `OnboardingRepositoryImpl` → `AppSettingsStore` |
| Splash | onboarding/session state, startup policy | onboarding contract (indirect) | local settings store |
| Profile | load/save preference use cases, `AuthController` | `ProfileRepository` | `ProfileRepositoryImpl` → `FirestoreService` |
| Scanner | scanner use cases, camera/gallery flow | `ScannerRepository` | `ScannerRepositoryImpl` |
| Meal Analysis | recognition, reference, storage, validator contracts; `FoodMatcher`; `NutritionCalculator`; `CreateMealUseCase`; auth session | `FoodRecognitionProvider`, `FoodReferenceRepository`, `MealImageStorage`, `MealImageValidator`, `MealRepository` | `GeminiFoodRecognitionProvider`, `UsdaFoodDataCentralRepository`, `FirebaseMealImageStorage`, `LocalMealImageValidator`, `MealRepositoryImpl` |
| Meal History | watch/delete use cases, auth session | `MealRepository` | `MealRepositoryImpl` → `users/{uid}/meals` |
| Home | auth session, day watch use case, `ProfileController` | `MealRepository`, `ProfileRepository` (indirect) | `MealRepositoryImpl`, `ProfileRepositoryImpl` |
| AI Assistant | send-message use case | `AiAssistantRepository` | `AiAssistantRepositoryImpl` (returns `null`) |

### Cross-feature dependencies

- Meal Analysis depends on Scanner `MealImage` and Meal History `Meal`/`MealFoodItem`/create use case.
- Home and Meal History depend on Meal History domain/data for `Meal`, `DailyNutritionSummary`, and repository use cases.
- Home receives persisted targets through `ProfileController`; no target/meal data is hard-coded in the view.
- `app/routes` composes views and bindings, which is the expected composition-layer coupling.
- Provider and reference integrations are isolated behind contracts, so an OpenAI adapter or alternate food database can be added without changing the nutrition engine or UI.

---

## 5. State Management and Dependency Injection

- GetX controllers own presentation state and async flows; route bindings register feature controllers.
- `InitialBinding` and feature bindings register app-wide, permanent, and feature dependencies.
- `AuthController` is app-wide. `ProfileController` is app-wide/eagerly creatable for cold-start preference loading.
- `MealRepository` is a shared permanent registration; CRUD use cases are registered once and reused by Home, History, and Analysis.
- External integrations are permanent singletons: `JsonHttpClient`, `ApiKeyStore`, `FoodReferenceCache`, `FoodRecognitionProvider`, `FoodReferenceRepository`, `MealImageStorage`, and `MealImageValidator`.
- `MealAnalysisController` is lazy-created per route. It runs `requestAnalysis()` automatically when an image argument exists.
- Controllers use operation counters/subscriptions/workers to ignore stale streams after auth changes, refresh, date changes, or close.
- Snackbars are guarded by `Get.context`/`ScaffoldMessenger.maybeOf` checks in the controllers that emit them.

---

## 6. Persistence and Data Architecture

### 6.1 Local persistence

- **Hive `app_settings`** stores onboarding completion, with an in-memory fallback when Hive cannot open.
- **Hive `food_reference_cache`** stores USDA search results (6-hour TTL) and food details (24-hour TTL) as JSON values. It falls back to `InMemoryFoodReferenceCache` when the box is unavailable.
- No API key or credential is stored in either Hive box. Keys live in encrypted secure storage or compile-time defines.
- No local meal cache exists; meals are read from Firestore streams.

### 6.2 Firestore: account profile and preferences (`users/{uid}`)

- `AuthRepositoryImpl` reads first, creates when missing, preserves user-entered display names, backfills email/name, and never changes `uid` or `createdAt`.
- Preference root fields: `age`, `dietaryPattern`, `dietaryGoal`, `allergens`, `activityLevel`, `dailyNutritionTargets`, `languageCode`, `notificationsEnabled`.
- `ProfileRepositoryImpl` enforces authenticated ownership, applies timeouts, maps malformed values to safe defaults, writes only preference fields, and provisions missing documents via a merge write with identity fields.
- `ProfileController.canEditPreferences` prevents edits/saves before a successful load, so a failed load cannot overwrite remote preferences.

### 6.3 Firestore: meals (`users/{uid}/meals/{mealId}`)

- **Domain:** `Meal`, `MealPeriod`, `MealStatus`, `MealFoodItem`, `DailyNutritionSummary`, `MealRepository`, use cases.
- **Data:** `MealRepositoryImpl` + `meal_mapper.dart`.
- **Fields written:** owner, image references, meal period, `consumedAt`, server `createdAt`, canonical fields (`servingSize`, `servingUnit`, `protein`, `carbohydrates`, `fat`, `analysisStatus`) plus legacy aliases, detected foods, ingredients, confirmed `foodItems`, AI provenance, confirmation fields, and `nutritionSource`.
- **Statuses:** `pending`, `needsReview`, `analyzed`.
- **Mapping:** canonical-first reads with legacy fallback; malformed status/meal type/fractional calories are skipped; malformed food-item entries are skipped rather than invented.
- **Queries:** date-bounded reverse-chronological order by `consumedAt` and document ID; stable `(consumedAt, documentId)` pagination cursor.
- **Aggregation:** `DailyNutritionSummary` totals only complete meals; `DailyNutritionRemaining` keeps unavailable values `null`.
- **Confirmed-meal protection:** `updateMeal` reads the stored document before an unconfirmed update and rejects replacing a confirmed meal. Firestore rules independently reject a confirmed-to-unconfirmed update.

### 6.4 Firebase Storage: meal images

- **Contract:** `MealImageStorage` (`upload`, `delete`) + `UploadedMealImage`.
- **Implementation:** `FirebaseMealImageStorage`.
- **Path:** `meal_images/{uid}/{timestamp}_{uuid}.{extension}`.
- **Validation:** `LocalMealImageValidator` checks existence, non-empty content, a 10 MB limit, and JPEG/PNG/WebP/HEIC/HEIF magic bytes before any upload.
- **Persistence:** the meal stores the object path (`imageStoragePath`) and download URL (`imageUrl`).
- **Cleanup:** an uploaded object is deleted best-effort when the analysis screen closes without persisting a meal.
- **Rules:** `storage.rules` enforces owner-only access, a 10 MB cap, image content types, and default deny.

### 6.5 Rules and indexes (local, undeployed)

`firestore.rules` uses owner checks, field whitelists, enum validators, identity/timestamp preservation, confirmed-meal invariants, and no permissive rules. `firestore.indexes.json` declares the `meals` composite index `(consumedAt DESC, __name__ DESC)`. `firebase.json` references Firestore rules/indexes and `storage.rules`. Deployment is a manual action and remains unverified.

---

## 7. Routing Architecture

Routes are centralized in `AppRoutes` and registered in `AppPages`.

- Startup: Splash applies `StartupRoutePolicy` and replaces itself.
- Auth: sign-in/sign-up navigate into the authenticated app; sign-out resets session state and returns to Auth.
- Features: Home routes to Scanner/History/Assistant/Profile; Scanner hands `MealImage` to Meal Analysis; Analysis can return Home or Scanner.
- No global route guard exists; startup policy is the cold-start gate.

---

## 8. AI and Analysis Boundaries

### 8.1 Recognition contract

- `FoodRecognitionProvider` is provider-independent and reports provider/model/prompt versions for traceability.
- `RecognizedFood` contains identity, portion, confidence, and ambiguity only.
- AI is never asked for calories or macronutrients. Nutrition comes from USDA reference data and the domain calculator.

### 8.2 Gemini provider

- `GeminiFoodRecognitionProvider` is the only concrete implementation.
- Uses the Gemini Interactions endpoint, base64 image input, and a JSON schema through `response_format`.
- Parses structured text from interaction steps with legacy candidate/text fallbacks; tolerates fenced JSON.
- Maps missing keys, rejected keys, invalid requests, unsupported images, timeouts, rate limits, network failures, malformed responses, and no-food results to typed `FoodRecognitionException` values.
- Retries only transient failures, up to three attempts, with bounded backoff and `Retry-After` support.
- Never logs or includes keys, request URLs, image bytes, or raw payloads in user-facing errors.

### 8.3 Reference data and matching

- `UsdaFoodDataCentralRepository` reads per-100 g nutrients and household portions from the official APIs.
- `FoodMatcher` is deliberately conservative; weak or near-tied candidates are flagged ambiguous rather than auto-accepted.
- `FoodReferenceCache` keeps repeat searches/details off the network without caching secrets.

### 8.4 Nutrition engine

- `ServingConverter` converts mass units directly and uses USDA portions for household units; it never assumes a density.
- `NutritionCalculator` scales per-100 g values, supports multiple items, and keeps any nutrient total `null` when an item lacks that nutrient.
- The engine preserves source IDs, match confidence, AI confidence, estimated-portion flags, and ambiguity metadata in persisted food items.

### 8.5 Review and save boundary

- The AI result is a proposal, not a confirmed meal.
- The user reviews names, portions, and USDA matches, then confirms explicitly.
- A confirmed save writes `analysisStatus: analyzed`, item nutrition, and provenance.
- A failed or unconfirmed analysis can save only a pending photo record with no nutrition.
- A confirmed meal cannot be replaced by an unconfirmed AI result in the repository or in rules.
- `AiAssistantRepositoryImpl` still returns `null`; the assistant UI remains unconnected and non-fabricated.

---

## 9. Testing (Source-Visible)

Focused tests exist for:

- Startup route policy, onboarding persistence, and auth/session/profile reconciliation
- Profile preference serialization, persistence, provisioning, UID changes, and failed-load protection
- Meal mapping, canonical/legacy fields, ownership handling, CRUD, pagination, date filters, and watch limits
- Daily nutrition summaries and remaining values
- Home and Meal History controller states
- Gemini recognition parsing, validation, and transport failures
- USDA search/details parsing, caching, failures, and retries
- Serving conversion, matching, multi-item calculation, and missing-nutrient behavior
- Image validation and the full mocked analysis/review/confirmation/save workflow
- Meal mapping of confirmed items/AI provenance and repository confirmed-overwrite protection

Tests are source-present only; none were executed. Gaps remain for Firestore/Storage emulator rules tests, widget coverage, live provider tests, and full integration coverage.

---

## 10. Architectural Invariants and Current Gaps

### Invariants to preserve

- No Firestore/SDK calls directly in UI widgets.
- No fabricated nutrition or AI analysis data.
- AI providers identify foods and portions only; nutrition comes from reference data.
- Missing nutrients stay `null`; they are never summed as zero.
- Authenticated UID is the ownership key for Firestore paths and Storage objects.
- Preference writes never touch identity fields.
- Failed/unfinished preference loads cannot enable remote writes.
- A confirmed meal is never downgraded or overwritten by an unconfirmed AI result.
- Malformed/mismatched meal documents and food items are skipped safely.
- Keys stay in secure storage/build defines, never logs, source, or Firestore.
- Navigation names come from `AppRoutes`; visual tokens come from the theme/core widgets.

### Current gaps / risks

- Runtime behavior and Firebase deployment are unverified.
- Only Gemini is implemented; OpenAI exists as a contract extension point.
- No in-app key management, backend proxy, App Check, or key-rotation flow.
- `needsReview` is modeled and rendered but not produced by the current analysis controller.
- Rules validate shapes/types/enums but only shallowly validate `foodItems` entries and nested nutrients.
- The repository's confirmed-overwrite check is read-before-write; deployed rules are the authoritative backstop.
- No `.firebaserc`, emulator suite, or rules test harness was found.
- Orphaned Storage cleanup is limited to closing an unsaved analysis screen.
- Some GetX composition responsibilities remain distributed, as is typical for the current structure.
