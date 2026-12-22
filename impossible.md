# impossible.md — jagagery-mobile

Things an agent **cannot do** here, or **must never attempt**. Read this before
starting a task. When you hit a new one, add it here and log the event in
[`learnings.md`](learnings.md).

## Toolchain and platforms

- Never upgrade Flutter (pinned 3.32.8) or migrate deprecated APIs inside a feature PR.
- Never change signing, bundle ids or permissions under `android/` or `ios/` without the founder.
- Cloud sessions have no emulator: `flutter run` is local only.

## Code

- Checkout, confirmation and cart totals are protected unless the task names them.
- Persisting the token or cart needs `shared_preferences`, a new dependency: ask first.
- Tests never call the network: mock the API client.

## Windows shell traps

- In Git Bash call `npm.cmd` / `npx.cmd`; plain `npm` is not found.
- `npx` with a quoted argument (`-t "two words"`) breaks in Git Bash: run it from PowerShell.
- `grep -P` is not supported here; use `grep -E` or the search tool.

## Protected code

- Never add the `protected-code-ok` label to a pull request, and never take a path out of `.github/protected-paths`: only the founder approves protected code. CI (`.github/protected_paths.py`) fails a PR that changes protected code or anything in `.github/` until the founder adds that label.
