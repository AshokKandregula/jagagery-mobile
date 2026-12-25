# jagagery-mobile — agent guide (detail)

> The short, binding rules are in [`../CLAUDE.md`](../CLAUDE.md); read that first.
> This guide keeps the full explanations. If the two ever differ, `CLAUDE.md` wins.
> The PR template is [`.github/pull_request_template.md`](../.github/pull_request_template.md)
> (GitHub fills it in on every new PR).

**Role:** Customer mobile app. **Consumes** the API contract. Platform-adaptive (iOS/Android).
**Stack:** Flutter 3.32.8 (stable) / Dart 3.8.1. Runtime dependencies: `http`, `cupertino_icons` and
`razorpay_flutter` (only in `lib/razorpay_window.dart`; tests use `test/fake_checkout_window.dart`).
Tests: `flutter_test`. Lints: `flutter_lints` 5.

> Project-wide rules, the API contract (`../jagagery/contract/openapi.yaml`) and
> the design system (`../jagagery/docs/design/`) live in the **hub**
> (`../jagagery/CLAUDE.md` → `docs/project-context.md`). Read that first.

## Operating mode: Class 2

You are handed **one independent feature or fix** and work on your own from
brief to finished pull request. A human does not watch the steps — they review
the PR. So the PR must stand on its own: tested, green, scoped, and honest about
what was assumed.

- You **may**: create a branch, edit code and tests, commit, push the branch,
  open and update the PR.
- You **may not**: push to `main`, merge or approve your own PR, enable
  auto-merge, bypass or change branch protection, edit CI to make a check pass,
  skip/delete/weaken a failing test, or use `--no-verify` / force-push to `main`.
- Human review is the gate. GitHub enforces green CI; a human reads the PR and
  merges it. You never merge, even when every check is green.

## Golden rules

1. **Never touch checkout or payment code** unless the task explicitly says so:
   `lib/screens/checkout.dart`, `lib/screens/checkout_revamp.dart`,
   `lib/screens/confirmation*.dart`, `lib/payments.dart`, `lib/razorpay_window.dart`,
   and the totals maths in `lib/cart.dart`.
2. **No secrets in the repo.** No keys, tokens, keystores or real credentials
   in source, tests or platform folders. Anything compiled into the app is
   extractable — treat it as public.
3. **The contract is the source of truth.** `lib/api.dart` mirrors
   `../jagagery/contract/openapi.yaml`. Never guess an endpoint or a field —
   the backend owns the shape.
4. **Money is display-only here.** Prices and totals come from the API as
   decimal strings (₹, 2 dp). Show them; never treat a client-computed total as
   the truth — the server recomputes every amount at checkout. Totals worked out
   on the client are a preview only and are never sent to the API as amounts.
5. **Adaptive UI.** Cupertino on iOS, Material 3 on Android, through
   `lib/adaptive.dart` and `lib/theme.dart` — no one-platform-only screens.
6. **Flutter version is pinned** (3.32.8) in CI. Do not upgrade Flutter or
   migrate deprecated APIs inside a feature PR — that is its own task.

## Workflow for every task

1. **Read first.** Hub context (`../jagagery/docs/project-context.md`), the
   contract (`../jagagery/contract/openapi.yaml`), this file, and the code +
   tests of the area you will change.
2. **Branch** from up-to-date `main`: `feat/<slug>`, `fix/<slug>` or
   `chore/<slug>`. One task = one branch = one PR.
3. **Test first.** Write or extend the failing test in `test/` (`*_test.dart`), then
   implement until it passes (red → green → refactor). Tests must not depend on
   today's date, the network, or a running backend — mock the API client.
4. **Thin vertical slice.** One small user-visible behaviour end to end. No
   drive-by refactors or unrelated clean-ups.
5. **Backend first.** If the API does not offer what you need, do not invent
   it here — the change starts in `jagagery-backend` (see "Stop and ask").
6. **Verify locally** — everything in "Definition of done".
7. **Open the PR** using `.github/pull_request_template.md`, then check CI. If the check fails,
   fix the cause and push again; never leave a red PR as "done".

## Stop and ask (do not guess)

Stop, and put the question in the PR description or ask the human, when:

- the task needs a change in protected code (checkout, confirmation, cart totals);
- the task needs an endpoint, field or behaviour that is **not in the contract**
  — that is a backend change first;
- it needs a new dependency, a new env variable/secret, or a build/CI change;
- it needs a Flutter/Dart upgrade, or native changes under `android/` or `ios/`
  (permissions, signing, bundle ids);
- it changes how sign-in, tokens or personal data are stored or sent (DPDP);
- the design system has no token/component for what the task needs;
- the brief is ambiguous enough that two reasonable readings give different code;
- an existing test fails for a reason unrelated to your change.

## Layout

```
pubspec.yaml · analysis_options.yaml
lib/
  main.dart · app.dart        entry + app shell/navigation
  adaptive.dart · theme.dart  platform-adaptive widgets + theme
  api.dart                    API client + models (mirrors the contract)
  cart.dart                   `CartModel` (ChangeNotifier) + cart maths  ← protected
  payments.dart · razorpay_window.dart  paying an order through Razorpay ← protected
  screens/                    one file per screen: detail, bag, checkout,
                              confirmation, tracking, account (+ `*_revamp.dart`)
  screens/checkout*.dart · confirmation*.dart                            ← protected
test/                         cart, models, screens, adaptive design, widget tests
android/ · ios/               platform projects
```

- Keep logic out of widgets: `CartModel` + pure cart maths, unit-tested.
- Effective-Dart conventions; small widgets; clear names; comments explain *why*.
- Token and cart are session-only today — persisting them
  (`shared_preferences`) is a new dependency: ask first.

## Build & test

```bash
flutter pub get
flutter analyze   # must report "No issues found!" (infos fail CI too)
flutter test      # must pass
flutter run       # on a device/emulator
```

### Reference images (goldens)

- `test/goldens/key_screens_test.dart` compares the key screens (catalog,
  product detail and tracking on Android and iOS, the bag with a pack and
  empty) with the images in `test/goldens/references/`. They pin layout,
  colour and spacing; text renders as blocks in tests.
- **References are made on Linux** (CI runs Linux): `flutter test
  --update-goldens test/goldens`, then look at every changed image before
  committing it. Never update them on Windows or macOS.
- On Linux the match is exact. Elsewhere `test/goldens/flutter_test_config.dart`
  allows 0.5% of the pixels to differ, for font and anti-aliasing differences.
  A local pass off Linux is not proof; only the Linux CI run is, and
  `--update-goldens` refuses to run there.
- A visible change updates its references in the same PR; the reviewer looks
  at the new images.

## Definition of done

1. `flutter analyze` reports no issues.
2. `flutter test` passes.
3. New behaviour has a test; a bug fix has a test that failed before the fix.
4. Only contract endpoints/fields are used; both platforms still render.
5. No secrets, no `print` debugging, no commented-out code, no unrelated files
   (`build/`, `.dart_tool/` are generated).
6. Work is on a branch and opened as a **pull request with assumptions noted**.
   Never push to `main`.
7. The `test` CI check is green on the PR.

## CI and branch protection

`.github/workflows/ci.yml` runs on every PR and on push to `main`:

| Check | What it runs |
|-------|--------------|
| `test` | `flutter pub get` → `flutter analyze` → `flutter test` (Flutter 3.32.8) |

`main` is protected: PR required, `test` required with the branch up to date,
conversations resolved, no bypass (admins included), no force pushes. GitHub
does not enforce an approval (one account cannot approve its own PRs), so the
human review is the merge itself. Details and the readiness checklist are in
the hub: `../jagagery/docs/CLASS2-SETUP.md`.
