#!/usr/bin/env bash
# Compares the parts of the code that go into each installer with what was built last (built/<app>), and starts a build where they differ.
# GO=true starts builds. Anything else only says what it would do. CODE is the folder with the code.
set -euo pipefail
CODE=${CODE:-code}
mark(){ (cd "$CODE" && git ls-tree -r HEAD -- "$@" | grep -v 'apps/README.md$' | sha256sum | cut -c1-40); }
# GitHub stops a job that waited 15 minutes for a free Mac. Then the newest build of an app is finished here, at most five times.
finish(){
  local id end try; read -r id end try < <(gh run list -w "build-$1.yml" -L 1 --json databaseId,conclusion,attempt --jq '.[0]|"\(.databaseId) \(.conclusion) \(.attempt)"') || return 0
  case "$1:$end" in
    *-windows:failure) ;;
    *-windows:*) return 0;;
    *:cancelled|*:failure) ;;
    *) return 0;;
  esac
  if [ "$try" -gt 5 ]; then echo "$1: build $id did not succeed in $try tries"; failed=1; return 0; fi
  if [ "${GO:-}" = true ]; then gh run rerun "$id" --failed; echo "$1: build $id tried again"; else echo "$1: build $id would be tried again"; fi
}
started= failed=
look(){ # app, then the folders and files that go into it
  local app=$1 now was; shift; now=$(mark "$@"); was=$(cat "built/$app" 2>/dev/null || true)
  if [ "$now" = "$was" ]; then echo "$app: nothing new"; return; fi
  if [ "${GO:-}" != true ]; then echo "$app: would be built"; return; fi
  gh workflow run "build-$app.yml" --ref main -f publish=true
  mkdir -p built && echo "$now" > "built/$app"; started="$started $app"; echo "$app: build started"
}
finish apps; finish study; finish lamppost; finish lamppost-windows; finish study-windows; finish workshop-windows
look apps apps icons/client-32.png icons/client-48.png icons/client-180.png icons/client-192.png icons/client-512.png icons/client-1024.png icons/client-mask-512.png icons/pro-32.png icons/pro-48.png icons/pro-180.png icons/pro-192.png icons/pro-512.png icons/pro-1024.png icons/pro-mask-512.png
look study study-app apps/shared
look lamppost lamppost-app apps/shared
look lamppost-windows rust/lamppost-native rust/crates/lantern-updater design/lamppost/news.json
look study-windows rust/study-native rust/crates/lantern-updater study/history.js
look workshop-windows rust/workshop-native rust/crates/lantern-updater
if [ -n "$started" ]; then
  git config user.name "Lantern builds"; git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git add built && git commit -qm "Started:$started" && git push -q
fi
if [ -n "$failed" ]; then exit 1; fi # so that GitHub sends an email
