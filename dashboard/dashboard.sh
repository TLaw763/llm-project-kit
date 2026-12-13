#!/usr/bin/env bash
# The project-kit dashboard on this machine: one card per registered project, each
# opening that project's status, tracker, roadmap, decisions and docs. Read-only.
#
#   bash dashboard.sh build            build into ~/.claude/project-kit/dashboard
#   bash dashboard.sh serve [port]     build, then serve on http://127.0.0.1:<port> (default 8765)
#
# Uses the registry (PROJECT_KIT_REGISTRY, default ~/.claude/project-kit/projects.md).
# Serves on localhost only. Needs python3 and git.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="${PROJECT_KIT_DASHBOARD_DIR:-$HOME/.claude/project-kit/dashboard}"

build() { python3 -I "$here/build.py" --out "$out" --title "${PROJECT_KIT_DASHBOARD_TITLE:-Projects}"; }

case "${1:-serve}" in
  build) build ;;
  serve)
    port="${2:-8765}"
    build
    echo "dashboard: http://127.0.0.1:$port  (Ctrl+C to stop; rebuild with: bash $here/dashboard.sh build)"
    cd "$out" && exec python3 -I -m http.server "$port" --bind 127.0.0.1
    ;;
  *) echo "usage: dashboard.sh build | serve [port]" >&2; exit 2 ;;
esac
