# learnings.md — jagagery-mobile (Slop Meter)

Every time **the founder corrects an agent**, or **a task or check fails for a
reason that had to be diagnosed**, add one row below before finishing the task.
The goal is that each row ends as an automatic check, so it never happens again.

- **Type:** `correction` (the founder had to correct, redo or reject work) or
  `failure` (a task, check or run failed and needed a diagnosis).
- **Status:** `check` = an automatic check now catches it · `rule` = written in
  `CLAUDE.md` or `impossible.md`, not checked automatically yet · `open` =
  nothing prevents it yet.
- Newest last. Never delete a row; update its status when a check lands.
- Something that cannot or must not be done goes in [`impossible.md`](impossible.md).

## Slop Meter

| Week (from Monday) | Corrections | Failures | Now `check` |
|--------------------|-------------|----------|-------------|
| 2026-11-30 | 0 | 1 | 1 |
| 2026-12-14 | 0 | 1 | 0 |
| 2026-12-21 | 0 | 3 | 3 |

## Log

| Date | Type | What happened | Root cause | Prevention | Status | Ref |
|------|------|---------------|------------|------------|--------|-----|
| 2026-12-06 | failure | `main` turned red with no code change: CI installed a newer Flutter whose deprecation notices fail `flutter analyze` | The Flutter version in CI was not pinned | Flutter pinned to 3.32.8 in CI | check | [mobile#1](https://github.com/AshokKandregula/jagagery-mobile/pull/1) |
| 2026-12-14 | failure | `CLAUDE.md` said the only runtime dependency is `http`; `pubspec.yaml` has two | Facts copied into the rules file by hand | Fixed; nothing checks it yet | open | [mobile#6](https://github.com/AshokKandregula/jagagery-mobile/pull/6) |
| 2026-12-23 | failure | An order from a tested lot said it had no certificate | The server sends `moisture_pct` as a number, the app read it as text, and the error was swallowed; the contract gives the certificate no field types and the test used text | The app accepts both, and `test/claims_test.dart` uses a number, as the server does | check | [mobile#14](https://github.com/AshokKandregula/jagagery-mobile/pull/14) |
| 2026-12-24 | failure | A payment message above the button was scrolled out of view | The card shrank when the message appeared | The screen goes to the top; a widget test checks it | check | [mobile#17](https://github.com/AshokKandregula/jagagery-mobile/pull/17) |
| 2026-12-25 | failure | A rejected sign-in called the server's sign-out after two branches were joined | One branch gave `Api.signOut` a new meaning while the other used it | `Api.forgetSession` is for this phone only; `test/orders_screen_test.dart` fails on the mix-up | check | [mobile#20](https://github.com/AshokKandregula/jagagery-mobile/pull/20) |
