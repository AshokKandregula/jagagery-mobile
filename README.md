# Verified Anakapalli Jaggery — Mobile (Flutter)

Single Flutter codebase, **platform-adaptive**: Cupertino UI on iOS, Material 3 on
Android — same brand, same backend, each platform's native grammar (design 3e–3j).

## Run it
```bash
flutter pub get
flutter run          # pick an iOS simulator or Android emulator
```
Backend must be running (`python manage.py runserver`). Base URL is chosen per platform
in `lib/api.dart` (Android emulator → `10.0.2.2:8000`, iOS sim → `localhost:8000`).

## Settings
Compiled into the app, so public: never put a secret in one.

| Setting | What it does |
|---|---|
| `FSSAI_LICENCE` | The shop's 14-digit FSSAI licence number, shown at the foot of the Shop tab. Not set: no screen mentions a licence. |

```bash
flutter run --dart-define=FSSAI_LICENCE=<your licence number>   # the same for flutter build
```

## What's built (foundation)
- `lib/api.dart` — typed API client (Product/Variant) hitting the catalog.
- `lib/main.dart` — adaptive root + Home:
  - **iOS**: `CupertinoSliverNavigationBar` large title, grouped cards.
  - **Android**: Material `AppBar` + `NavigationBar` bottom tabs, `Card`s.
- Smoke test in `test/widget_test.dart`. `flutter analyze` is clean.

## Remaining (per design system)
Product detail (sticky buy bar), checkout sheet, order tracking, OTP sign-in + DPDP
consent, bag/cart state, and payments — for both platform grammars.
