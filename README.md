# lantern-journal-downloads

Public build and check runner for **Lantern Journal**, **Lantern Practice** (legacy installer filenames `Lantern-Pro-*`), **Lantern Study**, and **Lamppost** (Windows, macOS, Linux, Android).

Get installers from https://lantern-apps.pages.dev/about/

## Workflows & Scripts

| Workflow / Script | Purpose |
| :--- | :--- |
| `.github/workflows/watch.yml` + `watch.sh` | Runs hourly (and on dispatch) to check whether app inputs changed since `built/<app>`, retries cancelled/failed runs (up to 5 times), and triggers matching build workflows. |
| `.github/workflows/checks.yml` + `checks.sh` | Runs after publishes and nightly (`23 3 * * *`). Executes build/start/rules/site checks, plus public-safe agent memory budget and static Rust hygiene checks when present, and live/full browser tests on nightly or dispatch. |
| `.github/workflows/build-apps.yml` | Builds Lantern Journal and Lantern Practice desktop (Electron, `1.0.1000+`) and Android (TWA) installers. |
| `.github/workflows/build-lamppost.yml` | Builds Lamppost for macOS, Linux, and Android. |
| `.github/workflows/build-lamppost-windows.yml` | Builds native Rust Lamppost for Windows (`1.0.5000+`, rollback release `lamppost-electron`). |
| `.github/workflows/build-study.yml` | Builds Lantern Study for macOS, Linux, and Android. |
| `.github/workflows/build-study-windows.yml` | Builds native Rust Lantern Study for Windows (`1.0.5000+`, rollback release `study-electron`). |
| `.github/workflows/build-workshop-windows.yml` | Builds Lantern Workshop for Windows (`1.0.100+`), after installing, updating and removing it on a clean computer. |

## Public Log Policy

Because this repository is public, `checks.sh` prints **only** `PASS` or `FAIL` for each check. On failure, full logs and JSON diagnostic reports are archived into the private draft release `checks-log` for the owner.
