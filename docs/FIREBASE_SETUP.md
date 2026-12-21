# NutriAI — Firebase Setup and Status

**Snapshot:** 19 November 2026  
**Firebase project:** `nutriai-e0df4`  
**Primary platform:** Android only  
**Verification:** repository/configuration inspection only; Firebase Console and runtime were not accessed  
**Code state:** includes Phase 1 session/account-profile changes, Phase 2 preference/meal persistence changes, and Phase 3 Stage 1 AI recognition, USDA reference data, secure image Storage, and confirmed-meal workflow. No Firebase command, deployment, analyzer, test, build, or app run was performed. **Do not claim runtime verification.**

---

## 1. Current Firebase Status

| Area | Repository status | External status | Runtime status |
|---|---|---|---|
| Firebase project ID | `nutriai-e0df4` in generated options and `google-services.json` | Not independently verified | — |
| Android package | `com.abdallah.nutriai.nutriai` in Gradle and `google-services.json` | Not independently verified | — |
| Firebase Android app ID | `1:445229035650:android:ba726ec9bef732b426849b` | Present in generated config | — |
| Firebase Core initialization | Implemented in `main.dart` | Android config file present | Not run |
| Email/password Authentication | Implemented in app code | **Reported enabled** in Console | Not run |
| Password reset email | Implemented through Firebase Auth | Email templates not verified | Not run |
| Cloud Firestore | Used for `users/{uid}` and `users/{uid}/meals/{mealId}` | Must be available/enabled | Not run |
| Account profile reconciliation | Read-first create/preserve/backfill; keeps session on Firestore failure | Requires deployed rules | Not run |
| Profile preference persistence | UID-scoped load/save, merge provisioning, failed-load edit guard | Requires deployed rules | Not run |
| Meal persistence | Create/read/watch/list/update/delete with confirmed-meal protection | Requires deployed rules and index | Not run |
| Firebase Storage | Meal-image upload/delete and download URLs under `meal_images/{uid}` | Bucket must be enabled; rules **not deployed** | Not run |
| Firestore security rules | Local `firestore.rules` referenced by `firebase.json` | **Deployment not verified** | Not run |
| Firestore indexes | Local `firestore.indexes.json` referenced by `firebase.json` | **Deployment not verified** | Not run |
| Storage security rules | Local `storage.rules` referenced by `firebase.json` | **Deployment not verified** | Not run |
| Local onboarding completion | Hive outside Firebase | — | Not run |
| Local USDA reference cache | Hive/memory outside Firebase | — | Not run |
| Gemini recognition | Direct HTTPS integration; key in secure storage or build define | Requires a valid Gemini key | No live call |
| USDA FoodData Central | Direct HTTPS integration; key in secure storage or build define | Requires a valid USDA key | No live call |
| Other Firebase products | No code integration | Functions/FCM/Analytics/Crashlytics/Remote Config not used | — |

“Implemented” means the repository contains coherent source/configuration. It does not mean the Console resource exists, rules/indexes are deployed, or behavior has been tested on a device.

---

## 2. Identifiers and Configuration Files

| Item | Value |
|---|---|
| Project ID | `nutriai-e0df4` |
| Project number | `445229035650` |
| Android application ID / namespace | `com.abdallah.nutriai.nutriai` |
| Firebase Android app ID | `1:445229035650:android:ba726ec9bef732b426849b` |
| Storage bucket in options | `nutriai-e0df4.firebasestorage.app` |
| Google Services config | `android/app/google-services.json` |
| FlutterFire options | `lib/firebase_options.dart` |
| Firebase CLI config | `firebase.json` |
| Firestore rules | `firestore.rules` |
| Firestore indexes | `firestore.indexes.json` |
| Storage rules | `storage.rules` |

Relevant source files include:

```text
lib/main.dart
lib/firebase_options.dart
lib/app/bindings/initial_binding.dart
lib/core/firebase/firebase_auth_service.dart
lib/core/firebase/firestore_service.dart
lib/core/firebase/firebase_bindings.dart
lib/core/network/json_http_client.dart
lib/core/network/network_bindings.dart
lib/core/security/api_key_store.dart
lib/core/security/security_bindings.dart
lib/core/media/image_format.dart
lib/features/auth/data/repositories/auth_repository_impl.dart
lib/features/profile/data/mappers/user_profile_mapper.dart
lib/features/profile/data/repositories/profile_repository_impl.dart
lib/features/profile/presentation/controllers/profile_controller.dart
lib/features/meal_analysis/data/services/gemini_food_recognition_provider.dart
lib/features/meal_analysis/data/services/usda_food_data_central_repository.dart
lib/features/meal_analysis/data/services/food_reference_cache.dart
lib/features/meal_analysis/data/services/meal_image_validator.dart
lib/features/meal_analysis/data/repositories/firebase_meal_image_storage.dart
lib/features/meal_analysis/presentation/controllers/meal_analysis_controller.dart
lib/features/meal_history/data/mappers/meal_mapper.dart
lib/features/meal_history/data/repositories/meal_repository_impl.dart
lib/features/meal_history/domain/entities/meal.dart
lib/features/meal_history/domain/entities/meal_food_item.dart
lib/features/meal_history/domain/usecases/{create_meal,get_user_meals,get_meal_by_id,update_meal,delete_meal,watch_meals_for_day}_usecase.dart
lib/features/home/presentation/controllers/home_controller.dart
lib/features/meal_history/presentation/controllers/meal_history_controller.dart
android/app/google-services.json
android/app/build.gradle.kts
firebase.json
firestore.rules
firestore.indexes.json
storage.rules
```

The Android plugin setup is present (`com.google.gms.google-services`, matching package IDs). The repository does **not** include `.firebaserc`, an emulator suite configuration, Cloud Functions, or hosting setup.

---

## 3. Platform Support

`DefaultFirebaseOptions.currentPlatform` supports **Android only**. Other platforms throw `UnsupportedError`, and no other platform folders are present. `lib/main_home_preview.dart` does not initialize Firebase and is visual-development only.

---

## 4. Initialization Flow

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final settingsStore =
      await HiveAppSettingsStore.open() ?? InMemoryAppSettingsStore();
  runApp(App(settingsStore: settingsStore));
}
```

Firebase initializes before `runApp`. `HiveAppSettingsStore.open()` initializes Hive, opens `app_settings`, and returns `null` on failure so the app can fall back to memory. `InitialBinding` registers core services, the shared JSON transport and key store, Firebase/auth/onboarding/meal dependencies, and eagerly registers profile preferences. Meal Analysis registers its provider/cache/storage dependencies when its route binding runs.

Initialization is unconditional and has no fallback error UI.

---

## 5. Firebase Authentication

### Implemented integration

| Capability | Implementation |
|---|---|
| Create account | `createUserWithEmailAndPassword` |
| Sign in | `signInWithEmailAndPassword` |
| Sign out | `signOut` |
| Password reset | `sendPasswordResetEmail` |
| Current user | `FirebaseAuth.currentUser` |
| Auth observation | `authStateChanges()` |
| Display name sync | best-effort `updateDisplayName` after Firestore name edit |
| Cold-start restoration | auth stream + profile reconciliation + startup policy |
| Error mapping | Firebase codes → `AuthException` → user-safe messages |

### `users/{uid}` reconciliation

1. Read the document first.
2. Create it when absent with authenticated UID, email, display name, and server `createdAt`.
3. Preserve a non-empty user-entered `displayName`; backfill email/name when appropriate.
4. Never update `uid` or `createdAt`.
5. Keep a valid Firebase Auth session even if the secondary Firestore step fails.

### Console requirements

- Confirm **Email/Password** under `Authentication → Sign-in method`.
- Review templates under `Authentication → Templates`.
- Verify registered users during runtime validation.

No email-verification gate, MFA, or account deletion flow is implemented.

---

## 6. Cloud Firestore

### 6.1 Account profile and preferences (`users/{uid}`)

**Identity fields**

| Field | Type | Required | Notes |
|---|---|---|---|
| `uid` | string | yes | Must match path ID and authenticated UID |
| `email` | string | yes | Normalized lowercase in mapper |
| `displayName` | string | yes | Trimmed; may be empty |
| `createdAt` | timestamp | yes | Server-set on create; preserved on update |

**Preference root fields**

| Field | Type | Notes |
|---|---|---|
| `age` | int \| null | Positive integer when present |
| `dietaryPattern` | string \| null | `vegetarian`, `vegan`, `pescatarian`, `omnivore`, `other`, `notSpecified` |
| `dietaryGoal` | string \| null | Nutrition focus: `balanced`, `proteinAware`, `generalWellness`, `other`, `notSpecified` |
| `allergens` | list<string> | Self-reported labels |
| `activityLevel` | string \| null | `sedentary`, `lightlyActive`, `moderatelyActive`, `veryActive`, `extremelyActive`, `notSpecified` |
| `dailyNutritionTargets` | map \| null | Optional `calories`, `proteinGrams`, `carbohydrateGrams`, `fatGrams` |
| `languageCode` | string \| null | Defaults to `en` when missing/malformed |
| `notificationsEnabled` | bool | Defaults to `false` when missing/malformed |

### 6.2 Meals (`users/{uid}/meals/{mealId}`)

**Implemented fields**

| Field | Type | Notes |
|---|---|---|
| `userId` | string | Must match path UID |
| `foodName` | string | May be empty for a pending draft |
| `imageUrl` | string \| null | Firebase Storage download URL after a successful upload |
| `imageStoragePath` | string \| null | Storage object path such as `meal_images/{uid}/{file}` |
| `imageSource` | string \| null | `camera` or `gallery` |
| `servingDescription` | string \| null | Optional serving text |
| `servingSize` / `servingGrams` | number \| null | Canonical/legacy serving amount |
| `servingUnit` | string \| null | Canonical serving unit |
| `calories` | int \| null | Calculated value only after confirmation |
| `protein` / `proteinGrams` | number \| null | Canonical/legacy protein |
| `carbohydrates` / `carbohydrateGrams` | number \| null | Canonical/legacy carbohydrates |
| `fat` / `fatGrams` | number \| null | Canonical/legacy fat |
| `mealType` | string | `breakfast`, `lunch`, `dinner`, `snacks` |
| `consumedAt` | timestamp | Day filter and ordering |
| `createdAt` | timestamp | Server-set on create; preserved on update |
| `analysisStatus` / `status` | string | `pending`, `needsReview`, or `analyzed` |
| `detectedFoods` | list<string> | Confirmed food names |
| `ingredients` | list<string> | Visible ingredients from recognition |
| `foodItems` | list<map> | Confirmed foods with reference identity, serving, nutrients, and confidence |
| `aiProvider` | string \| null | Recognition provider ID, for example `gemini` |
| `aiModel` | string \| null | Exact model identifier |
| `aiPromptVersion` | string \| null | Prompt/schema contract version |
| `aiConfidence` | number \| null | 0–1 |
| `aiRecognizedAt` | timestamp \| null | When recognition completed |
| `confirmedAt` | timestamp \| null | Explicit user confirmation time |
| `confirmedByUser` | bool | Explicit confirmation flag |
| `nutritionSource` | string \| null | `usda_fdc` when matched reference data contributed |

Each `foodItems` entry has:

| Field | Type | Notes |
|---|---|---|
| `name` | string | Name the user confirmed |
| `matchedName` | string \| null | USDA description |
| `fdcId` | string \| null | USDA FoodData Central ID |
| `dataType` | string \| null | Foundation, SR Legacy, Survey, or Branded |
| `source` | string | `usda_fdc` or `unmatched` |
| `quantity` / `unit` / `grams` | number/string/number \| null | Serving information |
| `calories` | int \| null | Calculated for this item |
| `proteinGrams` / `carbohydrateGrams` / `fatGrams` | number \| null | Nullable calculated nutrients |
| `matchConfidence` | number \| null | 0–1 |
| `aiConfidence` | number \| null | 0–1 |
| `isPortionEstimated` | bool | Gram weight came from a named USDA portion |
| `isAmbiguous` | bool | AI or match ambiguity flag |

Canonical names are written alongside legacy aliases. Reads prefer canonical fields and fall back to aliases. Malformed documents are skipped.

### 6.3 Firebase Storage: meal images

- Bucket: `nutriai-e0df4.firebasestorage.app`.
- Path: `meal_images/{uid}/{timestamp}_{uuid}.{extension}`.
- The app validates magic bytes (JPEG, PNG, WebP, HEIC/HEIF), rejects files over 10 MB, and uploads with the detected content type.
- Successful uploads produce a download URL stored in `imageUrl`; the object path is stored in `imageStoragePath`.
- Objects are deleted best-effort when an unsaved analysis screen closes.
- Storage rules require authentication and UID ownership, cap object size at 10 MB, restrict content types to image MIME types, and deny all other paths.

### 6.4 Not modeled

- No AI result collection; analysis data is written onto the existing meal record.
- No assistant conversation persistence.
- No image thumbnail/generation pipeline, retention policy, or orphan sweeper.

---

## 7. Security Rules

### 7.1 Firestore rule set (local)

`firestore.rules` is a hardened owner-only rules file. Key structure:

```rules
match /users/{userId} {
  allow get: if isProfileOwner(userId) && resource.data.uid == userId;
  allow list: if isProfileOwner(userId);
  allow create: if isProfileOwner(userId)
    && request.resource.data.uid == userId
    && request.resource.data.keys().hasAll(['uid','email','displayName','createdAt'])
    && request.resource.data.keys().hasOnly(profileKeys())
    && validProfileIdentity(request.resource.data)
    && request.resource.data.createdAt == request.time
    && validProfilePreferences(request.resource.data);
  allow update: if isProfileOwner(userId)
    && resource.data.uid == userId
    && request.resource.data.uid == userId
    && request.resource.data.keys().hasOnly(profileKeys())
    && validProfileIdentity(request.resource.data)
    && request.resource.data.createdAt == resource.data.createdAt
    && validProfilePreferences(request.resource.data);
  allow delete: if false;

  match /meals/{mealId} {
    allow get: if isProfileOwner(userId) && resource.data.userId == userId;
    allow list: if isProfileOwner(userId);
    allow create: if isProfileOwner(userId)
      && request.resource.data.userId == userId
      && request.resource.data.keys().hasAll([
        'userId','foodName','mealType','consumedAt','createdAt',
        'analysisStatus','status'
      ])
      && request.resource.data.keys().hasOnly(mealKeys())
      && validMealPeriod(request.resource.data.mealType)
      && validMealStatus(request.resource.data.analysisStatus)
      && validMealStatus(request.resource.data.status)
      && request.resource.data.createdAt == request.time
      && validMealFields(request.resource.data);
    allow update: if isProfileOwner(userId)
      && resource.data.userId == userId
      && request.resource.data.userId == userId
      && request.resource.data.keys().hasAll([
        'userId','foodName','mealType','consumedAt','createdAt',
        'analysisStatus','status'
      ])
      && request.resource.data.keys().hasOnly(mealKeys())
      && validMealPeriod(request.resource.data.mealType)
      && validMealStatus(request.resource.data.analysisStatus)
      && validMealStatus(request.resource.data.status)
      && request.resource.data.createdAt == resource.data.createdAt
      && validMealFields(request.resource.data)
      && (!isConfirmedMeal(resource.data)
        || isConfirmedMeal(request.resource.data));
    allow delete: if isProfileOwner(userId) && resource.data.userId == userId;
  }
}
```

Helper functions validate:

- Profile keys, identity types, dietary pattern, nutrition focus, and the full activity enum including `extremelyActive`.
- Meal keys including canonical/legacy aliases and analysis provenance fields.
- Meal period and status enums (`pending`, `needsReview`, `analyzed`).
- Non-negative numeric nutrition/serving fields, optional strings/timestamps, and confidence values in 0–1.
- `foodItems` is limited to a list of at most 50 entries.
- A confirmed meal must have `confirmedByUser == true`, a timestamp, and `analysisStatus == 'analyzed'`.
- A stored confirmed meal cannot be updated into an unconfirmed state.

There are no permissive match blocks. Nested `dailyNutritionTargets`, individual `foodItems` entries, and their numeric fields are only shallowly validated.

### 7.2 Local index definition

`firestore.indexes.json` contains:

```json
{
  "indexes": [
    {
      "collectionGroup": "meals",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "consumedAt", "order": "DESCENDING" },
        { "fieldPath": "__name__", "order": "DESCENDING" }
      ]
    }
  ],
  "fieldOverrides": []
}
```

This matches the repository’s `consumedAt` filters/ordering and document-ID tie-break for day streams and pagination.

### 7.3 Storage rule set (local)

`storage.rules`:

```rules
rules_version = '2';

service firebase.storage {
  match /b/{bucket}/o {
    match /meal_images/{userId}/{fileName} {
      allow read: if isOwner(userId);

      allow create: if isOwner(userId)
        && request.resource.size > 0
        && request.resource.size <= 10 * 1024 * 1024
        && request.resource.contentType.matches(
          'image/(jpeg|png|webp|heic|heif)'
        );

      allow update, delete: if isOwner(userId);
    }

    match /{allPaths=**} {
      allow read, write: if false;
    }
  }

  function isOwner(userId) {
    return request.auth != null && request.auth.uid == userId;
  }
}
```

Update is allowed for the owner without re-checking content type/size; the app does not update existing objects. Consider tightening this if object replacement is ever introduced.

### 7.4 Deployment is manual and unverified

No rules or indexes were deployed by this work. `firebase.json` references all local rule/index files, but the repository has no `.firebaserc`.

Documented commands only (not run):

```bash
firebase login
firebase use --add nutriai-e0df4
firebase deploy --only firestore:rules,firestore:indexes,storage
```

Alternative if no alias is configured:

```bash
firebase deploy --project nutriai-e0df4 --only firestore:rules,firestore:indexes,storage
```

Console alternatives:

- Paste `firestore.rules` into `Firebase Console → Firestore Database → Rules` and publish.
- Create the composite index under `Firestore Database → Indexes` using the fields above.
- Paste `storage.rules` into `Firebase Console → Storage → Rules` and publish.
- Confirm the Storage bucket exists and is on the expected plan before uploads are tested.

Index creation can take time. If Firebase later requests a different index, add it to `firestore.indexes.json` as well as the Console.

---

## 8. Provider Keys and External Services

Gemini and USDA are **not Firebase services**. They are called directly over HTTPS through the shared JSON transport.

### Key lookup order

1. `flutter_secure_storage` with Android encrypted shared preferences.
2. Build-time `--dart-define` fallback:
   - `GEMINI_API_KEY`
   - `USDA_API_KEY`

Secure-storage names:

- `nutriai.gemini.api_key`
- `nutriai.usda.api_key`

No key is committed to source, written to Firestore, or logged. Error messages intentionally omit keys, URLs, image bytes, and raw provider payloads.

### Development build example (placeholder values only)

```bash
flutter run \
  --dart-define=GEMINI_API_KEY=YOUR_GEMINI_KEY \
  --dart-define=USDA_API_KEY=YOUR_USDA_KEY
```

### Production guidance

- A key compiled into a mobile app can be extracted. Prefer a trusted backend proxy that keeps provider keys server-side.
- If direct calls remain, apply strict API/key restrictions, quotas, and monitoring.
- Do not commit real keys, `.env` secrets, or service-account files.
- There is no in-app screen for entering or rotating keys in the current source.

### Provider endpoints used

| Provider | Use | Endpoint |
|---|---|---|
| Gemini | Food recognition | `POST https://generativelanguage.googleapis.com/v1beta/interactions` |
| USDA FDC | Search | `POST https://api.nal.usda.gov/fdc/v1/foods/search` |
| USDA FDC | Details | `GET https://api.nal.usda.gov/fdc/v1/food/{fdcId}` |

USDA search/detail responses are cached locally for 6/24 hours respectively. No keys are cached.

---

## 9. Implemented App Usage

| Operation | Implementation | Notes |
|---|---|---|
| Sign in/up/out/reset | `FirebaseAuthService` + `AuthController` | User-safe error mapping |
| Ensure/load account profile | `AuthRepositoryImpl.ensureUserProfile` | Read-first reconciliation |
| Update profile name | `AuthRepository.updateProfileDisplayName` | Firestore write plus best-effort Auth sync |
| Load/save preferences | Profile use cases, repository, controller | UID-scoped; failed loads block writes |
| Validate meal photo | `LocalMealImageValidator` | Magic bytes, size, existence |
| Upload/delete meal photo | `FirebaseMealImageStorage` | UID-scoped generated object names |
| Recognize foods | `GeminiFoodRecognitionProvider` | Structured identities/portions only |
| Search/read USDA food | `UsdaFoodDataCentralRepository` + cache | Typed failures; per-100 g data |
| Match/correct/review | `FoodMatcher`, controller, review widgets | Conservative matching; explicit correction |
| Calculate nutrition | `ServingConverter` + `NutritionCalculator` | Null-preserving estimates |
| Save confirmed meal | `CreateMealUseCase` / `MealRepositoryImpl` | Confirmed items, provenance, calculated totals |
| Save pending photo | `CreateMealUseCase` | Photo only; no fabricated nutrition |
| Update draft with analysis | `UpdateMealUseCase` / `MealRepositoryImpl` | Rejects confirmed-to-unconfirmed downgrade |
| Delete meal | `DeleteMealUseCase` / History UI | Confirmation dialog; owner-scoped delete |
| Read/watch meals | Get/watch use cases | Used by Home/History with real states and totals |
| Paginate day history | `getUserMeals`/watch limit | Stable `(consumedAt, documentId)` cursor |

---

## 10. Remaining Console / Project Setup

1. Confirm Email/Password provider.
2. Confirm the Firestore database exists in `nutriai-e0df4`.
3. Enable Firebase Storage for `nutriai-e0df4.firebasestorage.app`.
4. Run `flutter pub get` to regenerate `pubspec.lock` for the newly declared `firebase_storage` dependency.
5. Deploy `firestore.rules`, `firestore.indexes.json`, and `storage.rules`.
6. Create any additional indexes requested at runtime.
7. Verify Android app registration/package ID against `google-services.json`.
8. Configure Gemini and USDA keys through secure storage or restricted build defines.
9. Review password reset templates, provider key restrictions, quotas, and API key exposure before release.
10. Do not enable or assume Functions, FCM, Analytics, Crashlytics, or Remote Config until integrated.

---

## 11. Runtime Validation Still Needed

No runtime verification was performed. After Console setup and key configuration:

- Firebase initializes successfully and the Storage bucket is reachable.
- Registration, sign-in, sign-out, reset, and session restoration behave correctly.
- `users/{uid}` is created/reconciled without losing preferences.
- Preference changes save and restore across reload/cold start for the same account.
- A failed preference load does not overwrite remote preferences.
- Camera/gallery images are validated by bytes and rejected when empty, too large, or not an image.
- Uploaded images land under the signed-in UID; unsaved analysis cleanup deletes them.
- Gemini recognition returns identities/portions, and malformed/timeout/rate-limit cases surface honest errors.
- USDA search/details work with a valid key; missing/invalid keys and unmatched foods remain non-fabricated.
- Portion conversion, multi-item totals, and missing-nutrient behavior match expectations.
- User corrections and explicit confirmation gate the confirmed save.
- Home/History show confirmed items, totals, review labels, honest empty/error/loading states, refresh, date filtering, pagination, and remaining values.
- Delete confirmation removes only the selected owner-scoped record.
- Deployed Firestore/Storage rules deny unauthenticated and cross-user access.
- A confirmed meal cannot be overwritten by an unconfirmed update.
- Required indexes exist and queries succeed.

---

## 12. Security Notes

- Owner-only access on `users/{uid}`, `users/{uid}/meals/{mealId}`, and `meal_images/{uid}`.
- Profile deletion denied; meal deletion allowed only for the owner.
- `uid`/`createdAt`, meal owner/`createdAt`, and confirmed-meal invariants are enforced locally.
- Field whitelists, enum validators, non-negative numeric checks, image content-type/size checks, and default-deny Storage rules are local artifacts until deployed.
- Meal-image download URLs act as access tokens; do not log or expose them beyond the owner's UI.
- No App Check, emulator suite, rules tests, backend proxy, or release-hardening review was performed.
- Never write passwords or provider keys to Firestore. Keep every new field paired with matching rules and documentation.

---

## 13. Change-Management Rules

Update this document whenever project/app IDs, platforms, auth providers, Firestore collections/fields/rules/indexes, Storage paths/rules, external providers, SDK versions, initialization strategy, or relevant Console configuration changes. Do not record behavior as verified until runtime validation has actually been performed.
