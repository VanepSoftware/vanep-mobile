## Why

The API can now release a feature at runtime, per user (VAN-83, `GET /api/feature-flags`). The app needs one place to read those flags, so a feature can ship in the store turned off and be released later without a new version.

## What Changes

- New module `lib/modules/feature_flags/`: `FeatureFlagsCubit` holds the flags of the signed-in user, and `FeatureFlagGate` shows a widget only when its flag is on.
- The flags load when the session starts and again whenever the app returns to the foreground. Signing out turns them all off.
- Every flag is off by default: not loaded, unknown, or failed on the first load. After a failed refresh the last answer of the session stays.
- Constitution rule R09a.

**Out of scope:** the first real flag, and flags before sign-in. Firebase Remote Config keeps only `min_app_version`.

## Impact

- No visible change: no screen uses a flag yet.
- With an API that does not have the endpoint yet, the request fails and every flag stays off.
