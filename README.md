# Verified Anakapalli Jaggery — Mobile (Flutter)

Single Flutter codebase, **platform-adaptive**: Cupertino UI on iOS, Material 3 on
Android — same brand, same backend, each platform's native grammar (design 3e–3j).

## Run it
```bash
flutter pub get
flutter run          # pick an iOS simulator or Android emulator
```
Backend must be running (`python manage.py runserver`). A debug build finds it by itself
(Android emulator → `10.0.2.2:8000`, iOS sim → `localhost:8000`). A release build needs the
address of the real server: [`docs/RELEASE.md`](docs/RELEASE.md).

## What's built (foundation)
- `lib/api.dart` — typed API client (Product/Variant) hitting the catalog.
- `lib/main.dart` — adaptive root + Home:
  - **iOS**: `CupertinoSliverNavigationBar` large title, grouped cards.
  - **Android**: Material `AppBar` + `NavigationBar` bottom tabs, `Card`s.
- Smoke test in `test/widget_test.dart`. `flutter analyze` is clean.

## Remaining (per design system)
Product detail (sticky buy bar), checkout sheet, order tracking, OTP sign-in + DPDP
consent, bag/cart state, and payments — for both platform grammars.
