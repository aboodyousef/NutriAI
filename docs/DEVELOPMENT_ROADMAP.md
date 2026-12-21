# NutriAI — Development Roadmap

**Snapshot:** 19 November 2026  
**Current stage:** Phase 1 and the implemented Phase 2 scope remain source-complete. Phase 3 Stage 1 (AI recognition, USDA matching, nutrition calculation, secure image Storage, and confirmed-save workflow) is source-complete. Runtime, Firebase deployment, provider keys, and live API behavior remain unverified.  
**Constraint:** prioritize verified product behavior and honest data handling over new surface area. **Do not claim runtime verification.**

---

## 1. Current Position

### Source-complete / implemented in repository

- Visual identity, design system, and routed screens: Splash, Onboarding, Auth, Home, Scanner, Meal Analysis, Meal History, AI Assistant, Profile.
- GetX routing, bindings, controllers, lifecycle handling, and shared Firebase services.
- Firebase Core/Auth on Android and read-first `users/{uid}` account-profile reconciliation that preserves saved preferences.
- Session-aware startup routing and locally persisted onboarding completion (Hive with in-memory fallback).
- **Profile preference persistence:** `age`, dietary pattern, dietary goal/nutrition focus, allergens, activity level (including `extremelyActive`), daily calorie/protein/carbohydrate/fat targets, language, and notifications; UID-scoped load/save, safe defaults, merge provisioning, failed-load write guard, loading/saving/error/retry states.
- **Meal persistence foundation:** `Meal`/summary domain, Firestore-backed repository in `users/{uid}/meals/{mealId}`, canonical + legacy aliases, owner validation, CRUD, stable date/document-ID pagination, date filtering, and real-time day streams.
- **Home:** real persisted meals, daily totals, configured targets, remaining calories/protein/carbs/fat, and null-safe unavailable states.
- **Meal History:** selected-day stream, date navigation/picker, grouped timeline, detail sheet, confirmed deletion, load-more paging, refresh, review/confirmed labels, confirmed food items, and loading/error/empty states.
- **Phase 3 Stage 1 analysis workflow:** image validation by magic bytes, secure Firebase Storage upload/cleanup, provider-independent recognition contract with Gemini, structured JSON parsing and typed failures, USDA FoodData Central search/details with caching and conservative matching, serving conversion, null-preserving nutrition calculation, editable review/correction, explicit confirmation, and confirmed meal persistence with provenance.
- **Meal model/rules:** `foodItems`, AI metadata, confirmation fields, `nutritionSource`, `needsReview`, confirmed-meal downgrade prevention, expanded Firestore rules, and local Storage rules.
- **Firestore/Storage artifacts (local):** hardened owner-only rules, field whitelists/enums, confirmed-meal invariants, a composite `(consumedAt DESC, __name__ DESC)` index, and owner-only `meal_images/{uid}` Storage rules; all referenced by `firebase.json`.
- **Focused tests:** preference provisioning/guards, auth reconciliation preservation, canonical mapping, repository CRUD/pagination/downgrade protection, summaries/remaining values, Gemini/USDA parsing and failures, serving conversion, matching, multi-item/missing-nutrient calculation, image validation, and controller workflow states.

### Not implemented / not verified

- Runtime validation (`flutter pub get`/`analyze`/`test`, device/emulator runs) — **not executed**.
- Firebase Console verification and **Firestore/Storage rule/index deployment** — **not done**.
- Real Gemini/USDA calls, valid key configuration, quotas, and live provider behavior.
- User-facing API key entry/rotation, backend proxy, or key restriction workflow.
- OpenAI recognition adapter (contract extension point only). Gemini is the only concrete provider.
- AI Assistant provider responses.
- Meal editing of an already saved meal/nutrition; deletion is implemented.
- Rules emulator tests, broader widget/integration/provider tests, and production/release hardening.
- Orphaned Storage cleanup beyond closing an unsaved analysis screen.

---

## 2. Roadmap Principles

1. **No fabricated nutrition or AI data.** A failed or incomplete analysis stays pending/unavailable.
2. **AI identifies; reference data quantifies.** Providers return identities, ingredients, portions, and confidence — never calories or macros.
3. **User confirmation is mandatory.** Uncertain identities, portions, or matches remain editable and block a confirmed save until reviewed.
4. **Preserve Clean Architecture boundaries.** Providers, reference data, and Storage plug into domain contracts.
5. **Verify before expanding.** Runtime and deployed Firebase configuration must be validated before treating persistence or analysis as complete.
6. **UID-scoped ownership.** All user data and images are keyed by the authenticated Firebase UID and enforced in rules.
7. **Secrets never ship in source or logs.** Keys come from secure storage or non-committed defines, with production hardening still required.
8. **Ship vertical slices.** Validate capture → analysis → review → confirmed save → history/totals before broad expansion.

---

## 3. Immediate Validation Gate (Highest Priority)

- [ ] Run `flutter pub get`, `flutter analyze`, and `flutter test`; record results and fix issues.
- [ ] Deploy `firestore.rules`, `firestore.indexes.json`, and `storage.rules` to `nutriai-e0df4`.
- [ ] Confirm Firestore database, Firebase Storage bucket, Android app registration, and Email/Password provider in Console.
- [ ] Configure restricted Gemini and USDA API keys through secure storage or a non-committed build define.
- [ ] Run on an Android device/emulator and verify:
  - [ ] Auth/session restore, sign-in/sign-up/sign-out/reset
  - [ ] Preference load/save across reload and cold start
  - [ ] Failed preference load cannot overwrite remote data
  - [ ] Camera/gallery image validation, including oversized and non-image files
  - [ ] Storage upload path is UID-scoped; unsaved cleanup removes the object
  - [ ] Gemini recognition with a real photo and honest failure states for missing/invalid keys, timeouts, and rate limits
  - [ ] USDA search/details, missing-key behavior, and unmatched-food handling
  - [ ] Match correction, serving conversion, manual items, and confirmation reset after edits
  - [ ] Confirmed save creates the expected meal with items, nutrients, and AI provenance
  - [ ] Recognition failure can still save a pending photo record without nutrition
  - [ ] Home/History real data, totals, remaining values, review labels, loading/error/empty/refresh, date filtering, and pagination
  - [ ] Deletion confirmation and owner-scoped removal
  - [ ] Deployed rules deny unauthenticated/cross-user Firestore and Storage access
  - [ ] A confirmed meal cannot be overwritten by an unconfirmed update
  - [ ] Required indexes exist and queries succeed

**Exit criteria:** analyzer/tests pass (or issues are documented), rules/indexes deployed, provider keys configured safely, and the capture-to-confirmed-save loop is runtime-verified.

---

## 4. Phase 1 — Session, Onboarding, and Account Identity

**Status:** source-complete; runtime verification pending.

- [x] Session-aware startup routing and onboarding completion persistence
- [x] Auth/session observation and `users/{uid}` profile reconciliation
- [x] Unified identity and sign-out/account-switch cleanup
- [x] Focused auth/startup/profile session tests (source)
- [ ] Runtime/device verification and additional widget coverage as needed

---

## 5. Phase 2 — Preferences and Meal Persistence Foundation

**Status:** implemented Phase 2 scope is source-complete; runtime/deployment verification pending.

### Completed (source)

- [x] Typed preference model/mapper with safe defaults for missing/malformed values
- [x] UID-scoped load/save, preference-only writes, ownership checks, and controller states
- [x] Cold-start/auth-change loading, account reset, and failed-load overwrite guard
- [x] Missing `users/{uid}` provisioning via merge write with identity fields and post-read UID re-check
- [x] Profile UI wiring for preferences, activity level (`extremelyActive` included), and daily targets
- [x] Meal domain/entities/summary with pending drafts and no fabricated nutrition
- [x] Canonical meal fields plus legacy aliases in mapper/payloads/rules
- [x] Firestore-backed repository: create/get/list/update/delete/watch, date filters, stable pagination, ownership validation, malformed-doc skipping
- [x] Shared meal use-case registration for Home/History/Analysis
- [x] Home daily totals and remaining values from persisted meals plus persisted targets
- [x] Meal History day stream, date filter, grouping, details, deletion confirmation, and load-more
- [x] Local hardened Firestore rules and composite index definition
- [x] Focused tests for the implemented flows

### Remaining in this phase

- [ ] Deploy/verify rules and indexes; validate end-to-end Firestore behavior on device
- [ ] Validate create/update/delete and pagination in real UI flows
- [ ] Add Firestore emulator/rules tests and repository integration coverage
- [ ] Review and tighten validation UX while preserving safe defaults

**Exit criteria:** preferences and meals persist per UID across sessions in runtime, deployed rules enforce ownership, and Home/History/Analysis behave correctly without fabricated data.

---

## 6. Phase 3 — Meal Capture, Analysis Completion, and History Product Loop

**Objective:** complete the verified loop from capture to persisted, analyzed nutrition.

**Dependencies:** Phase 2 runtime validation and Firebase deployment.

### Stage 1 — Analysis foundation (source-complete)

- [x] Provider-independent `FoodRecognitionProvider` contract and recognition entities
- [x] Gemini provider with structured JSON schema, image input, parsing, validation, retries, and typed failures
- [x] Prompt/schema that returns identities, visible ingredients, portions, confidence, and ambiguity only — never nutrition
- [x] Secure key lookup through encrypted storage with a non-committed `--dart-define` fallback
- [x] Magic-byte image validation, 10 MB cap, and safe failure messages
- [x] Firebase Storage upload/delete under `meal_images/{uid}` with generated object names
- [x] USDA FoodData Central search/details, per-100 g nutrients, household portions, caching, and typed failures
- [x] Conservative `FoodMatcher` with ambiguity handling and manual USDA selection
- [x] `ServingConverter` and null-preserving `NutritionCalculator` for single/multi-item meals
- [x] Editable review items, manual add/remove, gram overrides, match correction, and confirmation reset on edits
- [x] Explicit confirmation gate and confirmed meal save with food items, calculated totals, and AI provenance
- [x] Pending photo-only save when recognition fails; no invented nutrition
- [x] Meal entity/mapper/store fields and confirmed-meal overwrite protection
- [x] Local Firestore and Storage rules for the new fields and image paths
- [x] Mocked tests for AI/USDA parsing, failures, matching, conversion, calculation, validation, and workflow
- [x] Preserved Meal Analysis design system and added review/status/match/editor UI

### Remaining in Phase 3

- [ ] Runtime/analyzer/test/build validation of Stage 1
- [ ] Deploy Firestore rules/indexes and Storage rules; verify owner-only access and confirmed-meal protection
- [ ] Configure restricted provider keys and run live Gemini/USDA smoke tests
- [ ] Add an in-app key configuration/rotation flow or a trusted backend proxy
- [ ] Add an OpenAI adapter behind `FoodRecognitionProvider` and verify provider swapping without changing the nutrition engine
- [ ] Persist/consume `needsReview` when a review is partially completed, if product scope requires it
- [ ] Tighten Firestore rules for individual `foodItems` entries and nested numeric fields
- [ ] Add rules-emulator, provider-contract, and widget tests for the review/dialog flows
- [ ] Add orphaned-image cleanup/retention policy
- [ ] Add meal editing if required by product scope
- [ ] Validate Home/History summaries for partial and complete nutrition data on device
- [ ] Add end-to-end provider/persistence tests with mocked transports

**Exit criteria:** a user captures/selects a meal, uploads it securely, receives real recognized foods, reviews and confirms matches/portions, saves reference-backed estimates, and sees accurate persisted history/totals — with every failure path remaining honest and unverified behavior eliminated.

---

## 7. Phase 4 — AI Nutrition Assistant

**Objective:** connect the assistant UI to a real provider with safe, non-fabricated behavior.

- [ ] Implement `AiAssistantRepository` provider integration with loading/error/retry/timeout handling
- [ ] Define conversation persistence/context policy and user-data boundaries
- [ ] Add nutrition guidance safety/disclaimer behavior and avoid presenting estimates as verified facts
- [ ] Add provider tests and runtime validation

---

## 8. Phase 5 — Personalization, Settings, and Polish

- [ ] Make language/notification controls functional or clearly scoped as unavailable
- [ ] Add provider-key configuration/rotation UX or backend-mediated configuration
- [ ] Complete accessibility, responsive, and UX polish across Home/History/Profile/Analysis
- [ ] Improve empty/loading/error messaging based on runtime findings
- [ ] Resolve onboarding asset/hygiene and other UI/documentation cleanup items

---

## 9. Phase 6 — Quality, Security, and Release Hardening

- [ ] Expand unit/controller/widget/integration coverage, including Firestore and Storage rules tests
- [ ] Production signing, API key/release configuration review, and Android release validation
- [ ] Move provider calls behind a trusted backend proxy and add App Check/abuse controls
- [ ] Add image retention/orphan cleanup and privacy review
- [ ] Observability/error reporting and security review
- [ ] Keep `docs/` synchronized with shipped behavior and deployment steps

---

## 10. Priority Backlog (Short Form)

### P0 — validate and stabilize

1. Run analyzer/tests/build/device verification for the current Phase 1–3 source.
2. Deploy Firestore rules/indexes and Storage rules; confirm Console configuration and bucket access.
3. Configure restricted Gemini/USDA keys and verify the full capture-to-confirmed-save loop on device.
4. Verify owner-only Firestore/Storage access and confirmed-meal downgrade protection.

### P1 — harden the analysis loop

5. Test provider failures, malformed responses, unmatched foods, missing nutrients, and image cleanup under real conditions.
6. Add rules-emulator, widget, and provider-contract tests.
7. Add key management/rotation or a backend proxy; tighten `foodItems` rule validation.
8. Decide whether a partial review writes `needsReview`, and implement it if required.

### P2 — extensibility and assistant

9. Add an OpenAI recognition adapter behind the existing contract.
10. Connect AI Assistant with honest error handling and safety disclaimers.
11. Finalize settings/localization/notification behavior and UX polish.

### P3 — release readiness

12. Security/release hardening, broader QA, orphan-image retention, and final documentation synchronization.
