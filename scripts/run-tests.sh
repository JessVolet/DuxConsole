#!/usr/bin/env bash
# Run the QML tests without opening windows. A visible qmltestrunner spawns
# real windows over the user's desktop, so offscreen is not optional.
set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-fast}"

export QT_QPA_PLATFORM=offscreen
export QT_QPA_PLATFORMTHEME=
export QT_QUICK_CONTROLS_STYLE=Basic

RUNNER="${QMLTESTRUNNER:-/usr/lib64/qt6/bin/qmltestrunner}"
[[ -x "$RUNNER" ]] || RUNNER="qmltestrunner"

cd "$PLUGIN_ROOT"
case "$MODE" in
    fast)
        exec "$RUNNER" -import tests/support -input tests/motion
        ;;
    full)
        exec "$RUNNER" -import tests/support -input tests
        ;;
    *)
        echo "usage: $0 [fast|full]" >&2
        exit 2
        ;;
esac
