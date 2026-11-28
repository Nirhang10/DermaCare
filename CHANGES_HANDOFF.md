# DermaCare Change Handoff

Last updated: 2026-11-28

This note describes the current implementation and validation state for the next
AI or developer continuing work in this repository. The working tree contains
changes from the conversation's earlier UI/auth requests as well as the later
"replace dummy data with real data" work. Do not assume every existing diff was
introduced in one isolated change, and do not reset or discard the dirty tree.

## User's requested direction

Replace fabricated/test patient data with the signed-in user's backend data
where an API exists. When no patient-data API exists, show a clear empty state
instead of invented records. The scope selected by the user was the whole app;
the work was not intended to add unrelated features.

## Shared API and authentication

- Added `Frontend/lib/core/network/api_client.dart`. It uses
  `ApiConstants.baseUrl`, attaches the saved access token as a Bearer token for
  authenticated requests, and has an unauthenticated `getPublic` for public
  catalog/policy reads.
- The auth provider now uses the real repository; the fake auth repository and
  mock-data selection flag were removed.
- Registration collects active mandatory consent policies and records consent
  after account creation. If consent recording fails after successful
  registration, the screen retains a retry path rather than asking the user to
  register the same account again.
- Account/profile operations use backend APIs for profile edits, password
  changes, and account deletion. Login/registration errors surface server
  validation details.
- Existing UI work from earlier requests is also in the tree: brighter theme
  tokens, auth input/validation updates, bottom-navigation shell, home
  navigation, and the logo asset.

## Data-backed app areas

### Onboarding and profiles

- `Frontend/lib/features/onboarding/presentation/providers/onboarding_provider.dart`
  now requires the user's completed onboarding selections and saves them to
  `/profile/skin/`, `/profile/lifestyle/`, `/hydration/goal/`, and
  `/routines/reminders/` before marking onboarding complete locally.
- Removed the invented 60 kg hydration-profile value. Onboarding does not
  submit height or weight because those values are not collected there.
- Medical history (allergies, conditions, medication, pregnancy/breastfeeding,
  notes) is included in the skin-profile request.
- Added `Backend/profiles/migrations/0002_skinprofile_medical_history.py` for
  the new skin-profile fields, and updated the serializer and profile tests.
- Profile display/edit flows use the authenticated user's backend account data.

### Hydration and routines

- Hydration state now uses `/hydration/today/`, `/hydration/log/`,
  `/hydration/goal/`, and `/routines/reminders/`; local sample tracking data is
  no longer the source of truth.
- Hydration API data without a valid server goal is rejected rather than
  silently defaulting to eight glasses. The goal-reached notification uses the
  user's configured goal.
- Removed the hydration undo action because the backend has no corresponding
  delete/decrement endpoint.
- Routine screens and the home routine card load `/routines/current/` and use
  `/routines/tasks/{task_id}/toggle/`. The backend serializer computes today's
  completion state from `RoutineTaskLog`; hydration goal PUT support was added.
- Updated the routine navigation test to use API-backed routine data and verify
  that the bottom navigation remains available.

### Doctors and appointments

- Deleted the fake doctors and fake appointments repositories.
- Added API repositories for public doctor/slot reads and authenticated
  appointment list/detail/booking/cancel/reschedule operations.
- Doctor and appointment screens now use server records, show loading/error/
  empty states, and no longer rely on fabricated reviews or appointments.
- Specialty filters send the backend's lowercase specialty code.
- The display-only fallback doctor-language list was removed.

### Prescriptions and progress

- Deleted fake prescription and fake progress repositories.
- Added API-backed prescription and progress repositories. Prescription data
  comes from `/prescriptions/`; progress photos come from `/photos/`; weekly
  check-ins come from `/prescriptions/check-ins/history/`.
- Replaced fabricated patient records/photos with server values. Where there is
  no general daily skin-journal CRUD API, the journal screen explains that data
  is unavailable rather than showing invented logs.
- Added parsing tests for prescriptions, photos, and weekly check-ins.

### Membership and payments

- Membership plans and current membership are loaded from `/memberships/plans/`
  and `/memberships/current/`. Displayed plan name, price, duration, features,
  and entitlements come from the API.
- Removed static membership-tier and payment-method models and the simulated
  payment-success flow.
- Checkout creates/uses a pending membership and payment order through
  `/memberships/select/` and `/payments/orders/create/`, initiates Khalti
  checkout through `/payments/checkout/initiate/`, and only shows success after
  `/payments/verify/` confirms payment and the backend returns an active
  membership.
- `Backend/payments/gateways/khalti.py` no longer returns a fake mock payment
  URL when gateway initialization fails; it returns an explicit validation
  error instead. A regression test covers this failure.
- Added the `url_launcher` dependency to open the Khalti checkout URL.
- Current frontend checkout implements Khalti only. The backend has eSewa
  support, but the Flutter UI does not currently implement eSewa's signed POST
  form submission.

### Notifications and remaining fabricated copy

- Notifications now load from `/notifications/`, mark individual items read at
  `/notifications/{id}/read/`, and mark all read at
  `/notifications/mark-all-read/`.
- Replaced the hardcoded sample reminders with loading, error, and empty states.
- Removed the hardcoded doctor's name, fixed eight-glass advice, and
  Kathmandu-specific location from the assistant's canned messages.

## Backend/API details to preserve

- API paths above are relative to `ApiConstants.baseUrl` (the backend's
  `/api/v1/` API root).
- Profile, hydration, routine, appointment-booking, membership-selection, and
  payment APIs require current consent where enforced by the backend. The user
  must have accepted the active mandatory policies before these calls succeed.
- Doctor/slot listing and membership-plan listing are public; user-owned data
  endpoints require authentication.
- Profile medical-history fields added are `allergies`, `current_medications`,
  `is_pregnant`, `is_breastfeeding`, and `additional_notes`.
- Routine completion is represented by `RoutineTaskLog`, not a field on the
  `RoutineTask` model.

## Other files changed in the conversation

Besides the feature-specific files described above, the current tree includes
these related changes:

- Backend auth/privacy/error handling: `Backend/accounts/serializers.py`,
  `services.py`, `views.py`, `tests/test_auth_flows.py`,
  `tests/test_data_privacy.py`, `Backend/core/exceptions.py`, and
  `Backend/core/tests/test_exceptions.py`.
- Backend profile/routine/payment support:
  `Backend/profiles/models.py`, `serializers.py`, `tests/test_profiles.py`;
  `Backend/routines/serializers.py`, `views.py`,
  `tests/test_rules_and_routines.py`; and
  `Backend/payments/gateways/khalti.py`, `tests/test_payments.py`.
- Frontend core/auth/profile UI: routing and shell, theme/color files,
  validators/input widgets, auth providers/repositories/screens, profile
  screens, `main.dart`, and the splash screen.
- Frontend feature files: home/hydration/routine, doctors/appointments,
  memberships/payments, notifications, onboarding, prescriptions/progress, and
  assistant screens/services. New repository/model files are located under each
  feature's `data/` and `domain/` folders.
- Removed fake repositories include auth, doctors, appointments,
  prescriptions, and progress.
- `Frontend/pubspec.yaml`/`pubspec.lock` and generated Linux/macOS/Windows
  plugin registration files reflect `url_launcher`.
- Current tree also contains a new logo asset and tests under
  `Frontend/test/core/` and `Frontend/test/features/`.

### New integration files

- `Frontend/lib/core/network/api_client.dart`
- `Frontend/lib/core/routing/app_shell.dart`
- `Frontend/lib/features/doctors/data/repositories/appointment_repository.dart`
- `Frontend/lib/features/doctors/data/repositories/doctor_repository.dart`
- `Frontend/lib/features/membership/data/repositories/membership_repository.dart`
- `Frontend/lib/features/membership/domain/models/membership_data.dart`
- `Frontend/lib/features/notifications/data/repositories/notification_repository.dart`
- `Frontend/lib/features/notifications/domain/models/notification_item.dart`
- `Frontend/lib/features/prescriptions/data/repositories/prescriptions_repository.dart`
- `Frontend/lib/features/profile/presentation/screens/change_password_screen.dart`
- `Frontend/lib/features/progress/data/repositories/progress_repository.dart`
- `Frontend/lib/features/progress/domain/models/weekly_skin_check_in.dart`
- `Frontend/lib/features/routine/presentation/providers/routine_provider.dart`
- `Backend/profiles/migrations/0002_skinprofile_medical_history.py`

### Removed fake implementations/models

- `Frontend/lib/features/auth/data/repositories/fake_auth_repository.dart`
- `Frontend/lib/features/doctors/data/repositories/fake_appointments_repository.dart`
- `Frontend/lib/features/doctors/data/repositories/fake_doctors_repository.dart`
- `Frontend/lib/features/membership/domain/models/membership_tier.dart`
- `Frontend/lib/features/membership/domain/models/payment_method.dart`
- `Frontend/lib/features/prescriptions/data/repositories/fake_prescriptions_repository.dart`
- `Frontend/lib/features/progress/data/repositories/fake_progress_repository.dart`

### Important existing files changed

- Backend: `Backend/accounts/{serializers,services,views}.py`,
  `Backend/core/exceptions.py`, `Backend/profiles/{models,serializers}.py`,
  `Backend/routines/{serializers,views}.py`, and
  `Backend/payments/gateways/khalti.py`, with focused tests alongside them.
- Frontend core: `Frontend/lib/core/routing/app_router.dart`,
  `Frontend/lib/core/services/{ai_assistant_service,notification_service}.dart`,
  `Frontend/lib/core/theme/`, `Frontend/lib/core/utils/`,
  `Frontend/lib/core/widgets/inputs/`, and `Frontend/lib/main.dart`.
- Frontend auth/profile: `Frontend/lib/features/auth/`,
  `Frontend/lib/features/profile/`, and the splash flow.
- Frontend data features: `Frontend/lib/features/home/`,
  `Frontend/lib/features/routine/`, `Frontend/lib/features/doctors/`,
  `Frontend/lib/features/membership/`, `Frontend/lib/features/notifications/`,
  `Frontend/lib/features/onboarding/`,
  `Frontend/lib/features/prescriptions/`, and
  `Frontend/lib/features/progress/`.
- Focused UI/data tests were added under `Frontend/test/core/` and
  `Frontend/test/features/`.

## Validation performed

- Flutter tests: `cd Frontend; flutter test` — all 22 tests passed.
- Flutter analysis: `flutter analyze --no-fatal-infos` passed. Plain
  `flutter analyze` reports info-level style lints (no errors or warnings were
  found in the captured output).
- Windows release build: `cd Frontend; flutter build windows --release` —
  succeeded.
- The debug build could not overwrite `derma_care.exe` because that executable
  was already running; it was not terminated.
- Backend tests:
  `cd Backend; .\.venv\Scripts\python.exe -m pytest profiles\tests\test_profiles.py routines\tests\test_rules_and_routines.py payments\tests\test_payments.py`
  — all 15 tests passed.
- Migration check:
  `cd Backend; .\.venv\Scripts\python.exe manage.py makemigrations --check --dry-run profiles`
  — no missing profile migration changes.
- Ruff check passed for the changed backend profile, routine, and payment files.
- `git diff --check` passed; Git emitted only line-ending conversion warnings for
  generated plugin files.

## Worktree cautions / next steps

- SQLite is the configured database for the current development phase.
  Django stores it in `Backend/db.sqlite3`; keep migration files and run
  `python manage.py migrate` after pulling schema changes.
- The working tree was already broadly dirty from the conversation's earlier
  requests and remains so. Do not run destructive reset/checkout commands or
  discard changes without inspecting them.
- Backend tests modified local SQLite/cache artifacts (`Backend/db.sqlite3`
  and Python `__pycache__` files); their original state was not established.
- Consider adding frontend integration tests for onboarding API payloads,
  notification actions, and the Khalti checkout/verification flow.
- Device-token registration exists in the backend at
  `/notifications/devices/register/`, but registering push tokens from Flutter
  is not implemented here.
- Verify the configured Khalti credentials and payment return URL in the
  deployment environment before treating live checkout as production-ready.
