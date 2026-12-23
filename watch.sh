#!/usr/bin/env bash
# Compares the parts of the code that go into each installer with what was built last (built/<app>), and starts a build where they differ.
# GO=true starts builds. Anything else only says what it would do. CODE is the folder with the code.
set -euo pipefail
CODE=${CODE:-code}
mark(){ (cd "$CODE" && git ls-tree -r HEAD -- "$@" | grep -v 'apps/README.md$' | sha256sum | cut -c1-40); }
started=
look(){ # app, then the folders and files that go into it
  local app=$1 now was; shift; now=$(mark "$@"); was=$(cat "built/$app" 2>/dev/null || true)
  if [ "$now" = "$was" ]; then echo "$app: nothing new"; return; fi
  if [ "${GO:-}" != true ]; then echo "$app: would be built"; return; fi
  gh workflow run "build-$app.yml" --ref main -f publish=true
  mkdir -p built && echo "$now" > "built/$app"; started="$started $app"; echo "$app: build started"
}
look apps apps icons/client-32.png icons/client-48.png icons/client-180.png icons/client-192.png icons/client-512.png icons/client-1024.png icons/client-mask-512.png icons/pro-32.png icons/pro-48.png icons/pro-180.png icons/pro-192.png icons/pro-512.png icons/pro-1024.png icons/pro-mask-512.png
look study study-app apps/shared
look lamppost lamppost-app apps/shared
if [ -n "$started" ]; then
  git config user.name "Lantern builds"; git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git add built && git commit -qm "Started:$started" && git push -q
fi
