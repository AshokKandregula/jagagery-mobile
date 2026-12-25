# jagagery-mobile — agent rules

Customer mobile app, platform-adaptive (Cupertino on iOS, Material 3 on
Android). **Consumes** the API contract. Flutter 3.32.8 (pinned) / Dart 3.8.1;
runtime dependencies `http` and `cupertino_icons`; tests `flutter_test`, lints
`flutter_lints` 5. Full explanations: [`docs/AGENT-GUIDE.md`](docs/AGENT-GUIDE.md).
If they differ, this file wins.

## Before anything else, read

1. `../jagagery/CLAUDE.md`, then `../jagagery/docs/project-context.md`
2. The contract `../jagagery/contract/openapi.yaml`
3. `../jagagery/docs/standards/00-common.md` + `mobile-flutter.md` (rule ids MO-xx)
4. `impossible.md` (never attempt) and `learnings.md` (past mistakes), then the
   code and tests of the screen you will change

## Operating mode (Class 2)

One feature or fix → one branch (`feat|fix|chore/<slug>`) → one PR. A human
reviews and merges. **Never:** push to `main`, merge or approve your own PR,
enable auto-merge, change branch protection, edit CI to make a check pass,
skip/delete/weaken a test, `--no-verify`, force-push.

## Protected code — do not touch unless the task names it

- `lib/screens/checkout.dart`, `lib/screens/checkout_revamp.dart`
- `lib/screens/confirmation*.dart`
- the totals maths in `lib/cart.dart`
- `lib/payments.dart`, `lib/razorpay_window.dart`
- CI fails a PR that changes these or `.github/` until the founder adds the `protected-code-ok` label; never add it yourself

## Forbidden patterns

- Secrets, keys, keystores or real credentials anywhere: what is compiled into
  the app can be extracted
- An endpoint or field that is not in the contract: `lib/api.dart` mirrors it;
  only `Api` uses `package:http` (MO-11)
- Treating a client-computed total as truth or sending it as an amount: money
  comes from the API as decimal strings and is display-only
- A one-platform screen: every screen uses `AdaptivePage` and
  `lib/adaptive.dart` / `lib/theme.dart`; decide platform only with
  `usesCupertino(context)`, navigate with `adaptivePush` (MO-16 to MO-18)
- Logic in widgets: what is computed from data goes in a pure function or
  model, unit-tested (MO-10); a new shared notifier is stop-and-ask (MO-14)
- Upgrading Flutter or migrating deprecated APIs inside a feature PR
- `print` debugging, commented-out code, `!` where a local can be promoted (MO-26)
- Tests that touch the network, a real backend or today's date: mock the client
- Drive-by refactors or unrelated clean-ups in a task PR

## API contract

`lib/api.dart` mirrors `../jagagery/contract/openapi.yaml`. Need something the
contract lacks? That is a backend change first, in `jagagery-backend`.

## Stop and ask

Protected code · anything not in the contract · a new dependency (persisting
the token or cart with `shared_preferences` is one), env variable, secret,
build or CI change · a Flutter/Dart upgrade or native changes under `android/`
or `ios/` (permissions, signing, bundle ids) · how sign-in, tokens or personal
data are stored or sent (DPDP) · no design token for what you need · a UI
request whose interaction is not spelled out (confirm it, or sketch it, before
building) · an ambiguous brief · a failing test unrelated to your change.

## Learnings and impossible things (Slop Meter)

Before you finish a task, add a row to `learnings.md` if the founder corrected
you, or a task or check failed for a reason you had to diagnose: what
happened, root cause, the rule or check that now prevents it, status. Add what
cannot or must not be done to `impossible.md`. A repeat becomes a check.

## Commands

```bash
flutter pub get
flutter analyze                    # must say "No issues found!" (infos fail CI)
flutter analyze lib/cart.dart      # analyse one file
flutter test                       # all tests
flutter test test/cart_test.dart   # one test file
flutter test --plain-name "GST"    # tests whose name matches
flutter run                        # on a device or emulator
```

Test first: write the test in `test/` (`*_test.dart`), run it and see it fail,
then make it pass. Run the one file while working, the full suite and analyze before the PR.

## Definition of done

1. `flutter analyze` reports no issues and `flutter test` passes
2. New behaviour has a test; a bug fix has a test that failed before the fix
3. Only contract endpoints and fields; both platforms still render
4. No secrets, `print` debugging, commented-out code or unrelated files
   (`build/`, `.dart_tool/` are generated)
5. PR opened from a branch with the template (`.github/pull_request_template.md`)
   filled in, assumptions listed, screenshots if the UI changed; CI `test` green
6. An agentic lesson or a founder correction is recorded in the hub
   (`../jagagery/docs/class3/journal.json`)

## Where things are

`lib/main.dart`, `app.dart` entry and navigation · `adaptive.dart`, `theme.dart`
adaptive widgets and theme · `api.dart` client and models · `cart.dart` cart
state and maths · `offers.dart` · `lib/screens/` one file per screen · `test/` ·
layout, CI and protection detail in [`docs/AGENT-GUIDE.md`](docs/AGENT-GUIDE.md).

This file must stay under 120 lines (CI checks it).
