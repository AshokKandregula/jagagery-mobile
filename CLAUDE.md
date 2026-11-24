# jagagery-mobile — agent context

**Role:** Customer mobile app. **Consumes** the API contract. Platform-adaptive (iOS/Android).
**Stack:** Flutter / Dart. Only runtime dep is `http`. Tests: `flutter_test`.

> Project-wide rules, the API contract (`../jagagery/contract/openapi.yaml`) and
> the design system (`../jagagery/docs/design/`) live in the **hub**
> (`../jagagery/CLAUDE.md`). Read that first.

## Build & test

```bash
flutter pub get
flutter analyze   # must be clean
flutter test      # must pass
flutter run       # on a device/emulator
```

- **Nothing is "done" without `flutter analyze` clean and `flutter test` green.**

## Conventions

- Adaptive UI: Cupertino on iOS, Material 3 on Android (`lib/adaptive.dart`, `lib/theme.dart`).
- API client in `lib/api.dart` — build against `contract/openapi.yaml`, never guess.
- Keep logic out of widgets: `CartModel` (`ChangeNotifier`) + pure cart math, unit-tested.
- Effective-Dart conventions; small widgets; clear names.
- Note: token/cart are session-only today — persist with `shared_preferences` when adding it.

## Done = PR

Branch → implement + tests → `flutter analyze` + `flutter test` green → PR → green CI → review → merge.
Never push to `main`.
