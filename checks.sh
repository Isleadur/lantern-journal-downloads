#!/usr/bin/env bash
# Checks the code in the folder "code". Prints only PASS or FAIL, because the log is public.
# built/checks-ok is the last code that passed: Study is tested when it changed since then. ALL=true: the live site and every test too.
set -uo pipefail
here=$PWD; log=$(mktemp -d); bad=
cd code
now=$(git rev-parse HEAD)
from=$(cat "$here/built/checks-ok" 2>/dev/null || true)
git merge-base --is-ancestor "${from:-none}" HEAD 2>/dev/null || from=$(git rev-parse HEAD~1)
check(){ # short-name, what it says, command
  local id=$1 name=$2; shift 2
  if "$@" >"$log/$id.txt" 2>&1; then echo "PASS  $name"; else echo "FAIL  $name"; bad=1; fi
}
belong(){ python3 scripts/build.py --check && git diff --exit-code --stat -- pro/index.html; }
starts(){
  python3 -m http.server 8765 --bind 127.0.0.1 >/dev/null 2>&1 & local s=$!
  sleep 2; python3 tests/smoke_check.py; local r=$?; kill $s; wait $s 2>/dev/null; return $r
}
tools(){ pip install --break-system-packages -q playwright cryptography pypdf && python3 -m playwright install --with-deps chromium; }
check build "Journal and Pro belong together" belong
check start "Journal and Pro start properly" starts
check rules "Every app follows the shared rules" python3 tests/rules_check.py "$from"
check site "The website and Lamppost's page are complete" python3 tests/site_check.py
if [ -f scripts/make_notes.py ]; then
  check notes "Lamppost notes.json matches source changelogs without BOM" python3 scripts/make_notes.py --check
fi
if [ -f scripts/check_downloads.py ]; then
  check downloads "Live download manifests and notes.json answer via GET" python3 scripts/check_downloads.py
fi
if [ -f scripts/workshop_smoke.py ]; then
  check workshop "Workshop navigation guard and smoke checks pass" python3 scripts/workshop_smoke.py
fi
if [ -f .agents/memory/scripts/check_memory_budget.py ]; then
  check memory "Agent rules, docs, and memory stay unified and within budget" python3 .agents/memory/scripts/check_memory_budget.py --root . --public-safe --report-file "$log/memory-report.json"
fi
if [ -f scripts/rust_migration_check.py ] && [ -d rust ]; then
  check rust "Rust crates pass static migration and hygiene checks" python3 scripts/rust_migration_check.py --workspace-root rust --skip-cargo --public-safe --report-file "$log/rust-report.json"
fi
rust_ws=; git diff --quiet "$from" HEAD -- rust/Cargo.toml rust/Cargo.lock rust/xtask rust/crates AGENTS.md GEMINI.md CLAUDE.md || rust_ws=1
if [ -f rust/Cargo.toml ] && command -v cargo >/dev/null 2>&1 && { [ -n "$rust_ws" ] || [ "${ALL:-}" = true ]; }; then
  check xtask "Shared Rust workspace passes fmt, clippy, tests, and index checks" bash -c 'cd rust && cargo -q xtask check --public-safe'
fi

study=; git diff --quiet "$from" HEAD -- study tests/browser/study.py || study=1
recent=
if [ "${ALL:-}" = true ]; then
  check live "The live site is there" python3 scripts/live_check.py
  check match "What is live matches the code, and every link and download answers" python3 scripts/match_live.py
  [ -n "$(git log --since='25 hours ago' --format=%h -- index.html sw.js manifest.json pro launcher about tests)" ] && recent=1
  [ "${GITHUB_EVENT_NAME:-}" = workflow_dispatch ] && recent=all
fi
if [ -n "$study$recent" ]; then check tools "The test browser is ready" tools; fi
case "$recent" in
  all) check tests "Every test" python3 tests/run_all.py ;;
  1) check tests "Every test except Study" python3 tests/run_all.py '!study'; [ -n "$study" ] && check study "Lantern Study keeps every word" python3 tests/run_all.py study ;;
  *) [ -n "$study" ] && check study "Lantern Study keeps every word" python3 tests/run_all.py study ;;
esac
cd "$here"
if [ -n "$bad" ]; then
  (cd "$log" && zip -q "$here/checks-log.zip" ./*)
  gh release view checks-log >/dev/null 2>&1 || gh release create checks-log --draft --title "Output of the last failed check" --notes "Only for the owner. Keep this a draft." >/dev/null
  gh release upload checks-log checks-log.zip --clobber && echo "The full output is in the draft release checks-log."
  exit 1
fi
mkdir -p built && echo "$now" > built/checks-ok
git add built/checks-ok
if ! git diff --cached --quiet; then
  git config user.name "Lantern builds"; git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git commit -qm "Checked [skip ci]"
  for i in 1 2 3; do git pull -q --rebase && git push -q && break; sleep 5; done
fi
