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

## Log

| Date | Type | What happened | Root cause | Prevention | Status | Ref |
|------|------|---------------|------------|------------|--------|-----|
| 2026-12-06 | failure | `main` turned red with no code change: CI installed a newer Flutter whose deprecation notices fail `flutter analyze` | The Flutter version in CI was not pinned | Flutter pinned to 3.32.8 in CI | check | [mobile#1](https://github.com/AshokKandregula/jagagery-mobile/pull/1) |
| 2026-12-14 | failure | `CLAUDE.md` said the only runtime dependency is `http`; `pubspec.yaml` has two | Facts copied into the rules file by hand | Fixed; nothing checks it yet | open | [mobile#6](https://github.com/AshokKandregula/jagagery-mobile/pull/6) |
