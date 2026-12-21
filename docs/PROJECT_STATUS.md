# NutriAI — Project Status Report

**Status snapshot:** 19 November 2026  
**Repository:** `C:\Users\LENOVO\StudioProjects\NutriAi`  
**Audit method:** direct source/configuration inspection and implementation work in this session  
**Application source changed:** yes — Phase 3 Stage 1 AI food recognition, USDA matching, nutrition calculation, secure image Storage, review/confirmation workflow, meal model/rules changes, tests, and documentation fixes

> **Verification notice**
>
> This report describes what is present in the repository after the Phase 3 Stage 1 source changes and issue fixes. No Flutter commands, dependency resolution, analyzer run, test run, build, or device/emulator run was performed. A capability is described as implemented in source when it can be verified in code/configuration; this does **not** mean it has been runtime-tested. Firebase Console state, rule deployment, API-key configuration, and live provider behavior are distinguished from repository state. **Do not claim runtime verification.**

---

## 1. Executive Summary

NutriAI is a Flutter/Dart Android-focused application for AI-assisted nutrition tracking.

- **Phase 1 (source-complete):** Firebase Auth/session handling, local onboarding persistence, startup routing, and `users/{uid}` account-profile reconciliation.
- **Phase 2 (source-complete in the implemented scope):** UID-scoped preference persistence, meal persistence, Home/History integration, pending draft saving, deletion, daily target/remaining calculations, hardened local Firestore rules, a local composite index, and focused tests.
- **Phase 3 Stage 1 (source-complete):** a provider-independent food-recognition contract with Gemini as the initial provider, secure meal-photo validation and Firebase Storage upload, USDA FoodData Central search/details with caching and conservative matching, a standalone nutrition calculation engine, editable review/correction, explicit user confirmation, confirmed meal persistence with provenance, Storage security rules, and mocked tests.

The analysis flow now works as a complete source-level vertical slice:

```text
capture/select → validate bytes → secure Storage upload → AI identifies foods
→ editable items → USDA matching → serving conversion → nutrition estimate
→ user correction → explicit confirmation → Firestore save → Home/History stream
```

Still absent or unverified: any runtime execution, deployed rules, configured provider keys, a live end-to-end API call, an AI Assistant provider, and a concrete OpenAI adapter. OpenAI extensibility exists only at the contract boundary.

---

## 2. Scope and Verification

### Inspected/modified areas

- Core networking, API-key access, and image-format detection (`lib/core/network`, `lib/core/security`, `lib/core/media`)
- Meal Analysis domain, data, presentation, bindings, validation, storage, AI provider, USDA repository, matching, and calculation
- Meal History entity, mapper, repository guard, details sheet, and history card
- Firestore rules, Storage rules, `firebase.json`, and `pubspec.yaml`
- Tests under `test/features/meal_analysis/` and updated meal history tests
- Project documentation under `docs/`

### Not verified

- `flutter pub get`, `flutter analyze`, `flutter test`
- App build/run on an Android device or emulator
- Firebase Console state
- Firestore database existence/region, rule deployment, and index deployment
- Firebase Storage bucket provisioning and Storage rule deployment
- Live Gemini or USDA API behavior, quotas, billing, or key validity
- End-to-end auth, camera/gallery, upload, analysis, confirmation, save, Home, and History behavior at runtime

### Labels

| Label | Meaning |
|---|---|
| **Complete (source)** | Implementation is coherent in repository source/configuration |
| **Partial (source)** | Implemented in part; important behavior or integration is still missing |
| **Not started** | No meaningful implementation beyond contracts/placeholders |
| **Runtime unverified** | No execution/validation performed |
| **Console/deployment unverified** | Requires Firebase Console/admin action or live verification |

---

## 3. Current Implementation Status

| Area | Status | Notes |
|---|---|---|
| Splash/startup routing | **Complete (source)** | Onboarding/session-aware policy and Splash flow implemented; runtime unverified |
| Onboarding | **Partial (source)** | UI and local completion persistence implemented; asset/runtime caveats remain |
| Authentication/account profile | **Complete (source)** | Email/password auth, session observation, reset, sign-out, and read-first `users/{uid}` reconciliation |
| Profile preference persistence | **Complete (source)** | Typed preferences, UID-scoped load/save, safe defaults, failed-load edit guard, missing-document provisioning, loading/saving/error/retry states |
| Home dashboard | **Complete (source)** | Real persisted day stream, daily totals and remaining values from configured targets, honest loading/error/empty states |
| Scanner capture | **Complete (source)** | Camera/gallery acquisition and `MealImage` handoff; runtime unverified |
| Meal Analysis | **Complete (source)** | Validate → upload → recognize → match → review → confirm → save workflow with explicit failures and cleanup; runtime unverified |
| AI food recognition | **Complete (source)** | Provider-independent contract and Gemini provider with structured JSON, typed errors, retries, and no nutrition in the AI schema |
| USDA reference data | **Complete (source)** | FoodData Central search/details, per-100 g nutrients, portions, cache, and typed failures |
| Nutrition calculation | **Complete (source)** | Conservative matching, serving conversion, multi-item scaling, and null-preserving missing nutrients |
| Meal image Storage | **Complete (source; deployment unverified)** | Firebase Storage upload under `meal_images/{uid}`, generated object names, cleanup, and local security rules |
| Meal History | **Complete (source)** | Real persisted day stream, date filtering, pagination, detail sheet, deletion, review-state labels, confirmed food items, and loading/error/empty states |
| AI Assistant | **Partial (source)** | UI present; provider remains unconnected |
| Firestore rules/indexes (local) | **Complete (source)** | Owner-only rules, expanded meal fields, confirmation invariants, and a local composite index; deployment unverified |
| Storage rules (local) | **Complete (source)** | Owner-only image path, size/content-type limits, default deny; deployment unverified |
| Automated tests | **Complete (source coverage for implemented flows)** | Mocked AI/USDA/nutrition/validator/controller tests present; not executed |

---

## 4. Phase 3 Stage 1 Implementation Summary

### 4.1 End-to-end workflow

`MealAnalysisController` runs the workflow in this order:

1. Accept the Scanner `MealImage` and validate its path, existence, size, and magic bytes.
2. Upload the validated image to Firebase Storage under the authenticated UID.
3. Ask the recognition provider for structured food identities, visible ingredients, portions, and confidence.
4. Create editable review items. Each item can be corrected, removed, or added manually.
5. Match each name to USDA candidates. Strong, unambiguous matches load food details automatically; weak or tied matches wait for the user.
6. Convert the serving to grams and scale USDA per-100 g nutrients.
7. Show totals and per-item values with an explicit estimate disclaimer.
8. Require the user to confirm the reviewed items and portions before saving.
9. Save a new confirmed meal with food items, calculated nutrition, and AI/confirmation provenance.
10. Home and Meal History update through their existing real-time Firestore streams.

Safety behavior:

- Analysis starts automatically when the route receives an image.
- Save is blocked during analysis/matching, before upload completes, without auth, after successful save, and before confirmation when items exist.
- Recognition failure can still save an honest pending photo record with no nutrition.
- Editing, removing, or adding items resets confirmation.
- Closing an unsaved review attempts to delete the uploaded image.
- A confirmed analysis saves a new meal; it does not overwrite an existing confirmed meal.

### 4.2 Recognition contract and Gemini provider

Contract:

- `FoodRecognitionProvider` exposes `providerId`, `modelId`, `promptVersion`, and `recognizeFoods(imagePath)`.
- `FoodRecognitionResult` carries recognized foods, visible ingredients, provider metadata, timestamp, and average confidence.
- `RecognizedFood` carries name, optional quantity/unit, confidence, ambiguity flag, and ambiguity reason.

Gemini implementation:

- Provider ID: `gemini`.
- Default model: `gemini-3.5-flash-lite`.
- Prompt version: `2026-11-19.1`.
- Endpoint: `POST https://generativelanguage.googleapis.com/v1beta/interactions`.
- Request: text prompt plus base64 image with MIME type detected from file bytes; structured output requested through `response_format` and a JSON schema.
- Schema fields: `foods[]` with `name`, `quantity`, `unit`, `confidence`, `ambiguous`, `ambiguityReason`; plus `visibleIngredients[]`. The schema deliberately contains **no** nutrition fields.
- Prompt rules forbid inventing calories or macronutrients, inferring hidden ingredients, guessing brands, and claiming certainty when the photo is ambiguous.
- Parsing tolerates JSON wrapped in a fenced code block and reads text from `steps[].content[]`, then legacy candidate/content shapes, then `output_text`/`text`.
- Validation requires a non-empty name and confidence; confidence is clamped to 0–1; a quantity is only accepted when positive and paired with a unit; foods are capped at 20 and ingredients at 50; an empty food list becomes `noFoodDetected`.
- Typed failures: `missingApiKey`, `invalidApiKey`, `invalidRequest`, `unsupportedImage`, `timeout`, `rateLimited`, `network`, `malformedResponse`, `noFoodDetected`, `unavailable`.
- Transient failures (timeouts, network, 408, 429, 5xx) retry up to three attempts with bounded exponential backoff and `Retry-After` support. Configuration and malformed-response failures are not retried.
- User-facing messages never include API keys, request URLs, image bytes, or raw provider payloads.

Keys come from encrypted secure storage first, then a non-committed `--dart-define` fallback.

### 4.3 Image validation and secure Storage

- Supported formats are detected from file headers, never extensions: JPEG, PNG, WebP, HEIC, and HEIF.
- Images must exist, be non-empty, and be at most 10 MB.
- Uploads use generated names: `meal_images/{uid}/{timestamp}_{uuid}.{ext}`.
- Generated object names prevent user filenames from escaping the owner folder.
- Storage rules enforce owner-only access, 10 MB limits, allowed image content types, and default deny.
- Unsaved uploads are deleted best-effort on screen close.

### 4.4 USDA FoodData Central integration

- Search uses the official `POST /foods/search` endpoint with query, bounded page size, and Foundation, SR Legacy, Survey (FNDDS), and Branded data types.
- Details use `GET /food/{fdcId}` and reject non-numeric identifiers before any request.
- Nutrients are read per 100 g:
  - Energy from nutrient 208/268 or IDs 1008/1062; kJ values are converted to kcal.
  - Protein from nutrient 203 or ID 1003.
  - Carbohydrate from nutrient 205 or ID 1005.
  - Fat from nutrient 204 or ID 1004.
- Household portions are parsed from `foodPortions` when amount, unit, and gram weight are valid.
- Missing nutrients remain `null`.
- Search cache TTL: 6 hours; details cache TTL: 24 hours.
- Hive-backed cache with in-memory fallback; stores only public reference data, never API keys.
- Typed failures for missing/invalid keys, invalid requests, not found, timeouts, rate limits, network failures, malformed responses, and unavailable data.

### 4.5 Matching, serving conversion, and nutrition engine

Matching:

- `FoodMatcher` normalizes names, removes stopwords and numeric tokens, and scores candidates with token coverage, F1 overlap, and phrase/exact bonuses.
- Automatic-match threshold is `0.6`.
- A weak score or a near tie within `0.05` is marked ambiguous instead of accepting a potentially wrong food.
- Automatic matching loads details only for strong, unambiguous candidates. Otherwise the user can search USDA and choose a record manually.
- A selected item records `fdcId`, source description, data type, match confidence, and whether the match was ambiguous.

Serving conversion:

- User gram override wins.
- Direct conversion for g, kg, mg, oz, and lb.
- Household/volume units such as piece, slice, cup, or bowl are resolved only through a matching USDA portion with a gram weight.
- No density is invented for unmatched volume units; the serving remains unresolved.

Calculation:

- Per-100 g values scale by resolved grams.
- Multiple items are summed per nutrient.
- If any item lacks a nutrient, the meal total for that nutrient stays `null`.
- Unmatched items and unresolved servings contribute no fabricated nutrition.
- Item-level nutrition, servings, and match/confidence metadata are persisted for review.
- Calories are rounded only when converting calculated values into meal/item integers; macro values remain decimal grams.

### 4.6 Review, confirmation, and save semantics

- The analysis screen presents editable names, portions, and matches.
- User corrections, manual additions, and removals clear confirmation.
- Explicit confirmation is mandatory before saving.
- Nutrition is described as an estimate from USDA reference data, not laboratory measurement.
- Confirmed saves write `analysisStatus: analyzed` and provider metadata; pending photo-only saves use `pending` with no nutrition.
- Provider metadata is attached only when a recognition result actually contributed.

### 4.7 Persistence model and confirmed-overwrite protection

`Meal` now carries confirmed food items and provenance:

- `foodItems: List<MealFoodItem>` — name, matched reference name, `fdcId`, data type, source, quantity/unit/grams, nullable nutrients, match/AI confidence, and ambiguity flags.
- `aiProvider`, `aiModel`, `aiPromptVersion`, `aiConfidence`, `aiRecognizedAt`.
- `confirmedAt`, `confirmedByUser`, `nutritionSource`.
- `MealStatus` now includes `pending`, `needsReview`, and `analyzed`.
- `Meal.isConfirmed` requires both a confirmation time and the confirmed flag.

Persistence behavior:

- `meal_mapper.dart` serializes/parses all new fields and skips malformed items.
- `MealRepositoryImpl.updateMeal` reads the stored document before an unconfirmed update and rejects replacing a confirmed meal.
- Firestore rules independently reject confirmed-to-unconfirmed updates.

### 4.8 UI integration

The existing visual identity and design-system widgets are retained. Added/updated:

- `MealReviewSection` shows per-item AI/match state, ambiguity, estimated portions, manual add/remove, and explicit confirmation checkbox with estimate disclaimer.
- `NutritionOverviewSection` and `MacronutrientBreakdownSection` render only calculated or unavailable values; no placeholder zeroes.
- `FoodMatchDialog` supports USDA search and selection with loading/empty/error states.
- `MealItemEditorDialog` supports name, quantity, unit, and gram override.
- `MealDetailsSheet` and `MealHistoryCard` show review/confirmed labels, confirmed food items, and missing-nutrition messaging.
- `AnalysisStatusPanel` reports the exact step and honest failures without exposing provider payloads.

### 4.9 Local security rule changes

`firestore.rules` now:

- Accepts `needsReview` and the new meal fields.
- Validates confidence values within 0–1 and optional AI/confirmation timestamps.
- Requires a confirmed meal to have `confirmedByUser == true`, a timestamp, and `analysisStatus == 'analyzed'`.
- Rejects any update that turns a stored confirmed meal into an unconfirmed one.

`storage.rules` is new and enforces owner-only `meal_images/{userId}` access with size/content-type limits and default deny.

### 4.10 Dependencies and configuration

- Only new package: `firebase_storage: ^14.1.0`.
- Existing `dio`, `hive_ce`, `flutter_secure_storage`, and `uuid` packages support transport, caching, key storage, and object naming.
- `firebase.json` now references `storage.rules`.

---

## 5. Tests (Source-Present, Not Executed)

### Phase 3 Stage 1 test files

- `test/features/meal_analysis/gemini_food_recognition_provider_test.dart`
- `test/features/meal_analysis/usda_food_data_central_repository_test.dart`
- `test/features/meal_analysis/nutrition_calculator_test.dart`
- `test/features/meal_analysis/meal_image_validator_test.dart`
- `test/features/meal_analysis/meal_analysis_controller_test.dart`

### Coverage focus

- Gemini parsing, validation, malformed responses, empty food lists, confidence clamping, HTTPS errors, retries, rate limits, and transport failures
- USDA search/details parsing, per-100 g nutrients, portions, missing nutrients, caching and TTL expiry, malformed responses, invalid identifiers, missing/invalid keys, retries, rate limiting, and timeouts
- Serving conversion for mass units, USDA portions, user overrides, unknown units, and non-positive amounts
- Single/multi-item scaling, missing nutrients staying null, unmatched items, unresolved servings, and zero-gram overrides
- Conservative matching behavior: exact matches, near ties marked ambiguous, unrelated candidates, and empty candidates
- Image validation by magic bytes, misleading extensions, empty/oversized/missing files, and empty paths
- Controller upload/recognition/matching/review/confirmed-save workflow, duplicate-save blocking, pending save after recognition failure, missing USDA key handling, confirmation reset after edits, item removal/additions, upload cleanup, and invalid-image save blocking
- Meal mapping of confirmed items, AI metadata, missing nutrients, `needsReview`, and confirmation payloads
- Repository rejection of unconfirmed overwrites of confirmed meals while allowing valid confirmed updates

Tests use injected fakes and make no paid API calls.

### Not covered / not verified

- Live Gemini or USDA API calls
- Firebase Storage emulator or live upload/delete
- Firestore/Storage rules emulator tests
- Widget tests for the new review/dialog UI
- Secure-storage behavior on a device
- Any analyzer or test execution result

---

##  olla 1. Current Firebase Status

Firebase project remains unchanged from Phase 2, with local rules/indexes still in development. No manual modifications have been made to the `FIREBASE_SETUP.md` documentation. The document continues to reference the initial Firebase configuration, with no updates implemented yet.

---

## 5. Tests (Source-Present, Not Executed)

Continuing the existing test coverage for meal analysis and history features, the implementation maintains comprehensive test suites focused on meal repository behavior, profile controllers, auth repositories, and preference handling. The test coverage spans profile preference serialization, restoration, and error management, alongside meal history CRUD operations, pagination, date filtering, and watch limits. No runtime validation has been performed on these tests.

---

## 6. Firestore Schema and Security Changes (Local)

### Meal document fields added

| Field | Type | Notes |
|---|---|---|
| `foodItems` | list<map> | Confirmed foods with reference identities, servings, nullable nutrients, confidences, and ambiguity flags |
| `aiProvider` / `aiModel` / `aiPromptVersion` | string \| null | Recognition provenance |
| `aiConfidence` | number \| null | 0–1 |
| `aiRecognizedAt` | timestamp \| null | When recognition completed |
| `confirmedAt` | timestamp \| null | Explicit user confirmation time |
| `confirmedByUser` | bool | Explicit confirmation flag |
| `nutritionSource` | string \| null | `usda_fdc` when matched reference data contributed |
| `analysisStatus` / `status` | string | Now `pending`, `needsReview`, or `analyzed` |

Each `foodItems` entry carries `name`, `matchedName`, `fdcId`, `dataType`, `source`, `quantity`, `unit`, `grams`, `calories`, `proteinGrams`, `carbohydrateGrams`, `fatGrams`, `matchConfidence`, `aiConfidence`, `isPortionEstimated`, and `isAmbiguous`.

### Storage

- Path: `meal_images/{uid}/{timestamp}_{uuid}.{ext}`.
- Meal document: `imageStoragePath` stores the object path; `imageUrl` stores the download URL.
- Local rule file: `storage.rules`; referenced by `firebase.json`.
- Limits: owner-only, 10 MB, image content types, default deny.

### Security

- Confirmed meals cannot be downgraded by an unconfirmed update in either the repository or in rules.
- Profile identity/timestamp preservation and preference validation are unchanged.
- Nested `foodItems` shapes and numeric item fields are only shallowly validated in rules.
- Deployment of both Firestore and Storage rules remains a manual, unperformed action.

**Required manual action:** deploy `firestore.rules`, `firestore.indexes.json`, and `storage.rules` to `nutriai-e0df4`.

---

## 7. Remaining Console / Environment Setup

1. Confirm Email/Password sign-in is enabled.
2. Confirm the Firestore database exists for `nutriai-e0df4`.
3. Deploy `firestore.rules`.
4. Create the composite index per `firestore.indexes.json` under `Firestore Database → Indexes`.
5. Enable Firebase Storage for `nutriai-e0df4.firebasestorage.app`.
6. Deploy `storage.rules`.
7. Configure restricted Gemini and USDA API keys through secure storage or a non-committed build define.
8. Review password reset templates, provider key restrictions, quotas, and API key exposure before release.
9. Do not assume Functions, FCM, Analytics, Crashlytics, or Remote Config are configured or integrated.

---

## 8. Known Gaps and Unresolved Issues

- **Runtime unverified:** no dependency resolution, analyzer, tests, builds, device runs, or live API calls were performed.
- **Deployment unverified:** local Firestore and Storage rules/indexes may not match the deployed project.
- **Provider scope:** Gemini is the only concrete recognition provider. OpenAI exists only as an extension point; no adapter, model selection, or provider fallback is implemented.
- **Key provisioning UX:** no in-app key entry or rotation screen. Keys currently require secure-storage provisioning or build-time defines.
- **Direct-client key risk:** a mobile app calling Gemini/USDA directly exposes credentials; production should use a trusted backend proxy.
- **`needsReview` lifecycle:** the status is modeled, mapped, ruled, and labeled, but the current analysis controller saves only `pending` or `analyzed`; no flow produces `needsReview`.
- **Rules depth:** `foodItems` entries, nested nutrients, and per-field item constraints are only shallowly validated.
- **Read-before-write guard:** the repository check is not transactional; deployed rules are the authoritative backstop.
- **AI Assistant:** still unconnected and returns no fabricated responses.
- **Meal editing:** saving analysis creates a new meal; editing an existing saved meal/nutrition remains unimplemented.
- **Image lifecycle:** cleanup is best-effort on screen close only; no orphaned-object sweeping or retention policy.
- **No rules emulator suite, App Check, or live-provider integration tests.**
- **Analyzer cleanliness remains unverified.**

---

## 9. Recommended Next Phase

1. **Runtime validation gate:** run `flutter pub get`, `flutter analyze`, `flutter test`, then device/emulator verification; fix everything found.
2. **Firebase deployment/validation:** enable Storage, deploy Firestore rules/indexes and Storage rules, and verify owner-only access plus confirmed-meal protection.
3. **Provider smoke test:** configure restricted Gemini/USDA keys and run a single photo through upload, recognition, matching, confirmation, and History/Home propagation.
4. **Failure hardening:** exercise rate limits, timeouts, malformed responses, missing keys, unmatched foods, and cleanup with real device conditions.
5. **Extensibility:** add an OpenAI adapter behind the existing contract, then test provider swapping without changing the nutrition engine.
6. **Quality/security:** add rules-emulator, widget, and provider-contract tests; add key management or a backend proxy; enforce App Check; add image retention/orphan cleanup.
7. **Assistant and settings:** connect AI Assistant with honest error handling and safety disclaimers.

---

## 10. Change Log (19 November 2026)

### Analyzer issue corrections

- Fixed static/instance conflict in `gemini_food_recognition_provider.dart`.
- Fixed unnecessary null comparisons in `gemini_food_recognition_provider.dart` and `usda_food_data_central_repository.dart`.
- Fixed undefined `ServingResolution` type in `nutrition_estimate.dart` by adding missing import.
- Fixed undefined `_string` helper in `usda_food.dart` by moving the method to `UsdaFoodSummary` class.
- Fixed three null-aware expressions in `macronutrient_breakdown_section.dart` to be more explicit.
- Fixed unused optional parameter `error` in test helper `_FakeRecognitionProvider`.
- Fixed unused import `usda_food.dart` in test file `usda_food_data_central_repository_test.dart`.

### Phase 3 Stage 1 source changes

- Added recognition contracts, Gemini provider, image validation, Firebase Storage integration, USDA repository, nutrition engine, review workflow, and `meal_image_validator.dart`.
- Extended meal model, mapper, repository guard, Firestore rules, Storage rules, UI, and tests.
- Preserved all existing functionality, Clean Architecture, GetX, design system, and security.

No Flutter analyzer, test, build, or runtime command was executed for any of these fixes. The implementation is source-only and remains subject to manual validation.