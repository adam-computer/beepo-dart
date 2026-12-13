# Working on beepo (Dart / Flutter SDK)

- pub.dev package `beepo`. The Dart twin of `@getbeepo/sdk` (github.com/adam-computer/beepo-sdk, `src/index.ts`): same wire contract, field limits, retry rules, error fingerprint recipe and X-Beepo-Signature format. Keep them in sync.
- Deps: `http`, `crypto` only. Must compile for the web: `dart:io` only in `lib/src/env_io.dart` (conditional import).
- Checks: `dart analyze && dart test` (CI is off; run locally). `dart compile js example/main.dart -o /tmp/x.js` checks web.
- Release: bump `version` in pubspec.yaml + CHANGELOG.md, then `dart pub publish`.
