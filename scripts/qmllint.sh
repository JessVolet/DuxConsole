#!/usr/bin/env bash
# Lint DuxConsole with the real DMS QML modules.
# The repo keeps modules as Common/Services/... while QML imports qs.*, so build
# a temporary module root with generated qmldir files first.
set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DMS_ROOT="$(cd "$PLUGIN_ROOT/../.." && pwd)"
MODULES="$(mktemp -d "${TMPDIR:-/tmp}/duxconsole-qml-modules.XXXXXX")"
trap 'rm -rf "$MODULES"' EXIT

python3 - "$DMS_ROOT" "$MODULES/qs" <<'PY'
import pathlib, shutil, sys

source = pathlib.Path(sys.argv[1])
target = pathlib.Path(sys.argv[2])
for name in ("Common", "Services", "Widgets", "Modules", "Modals", "DCommon"):
    root = source / name
    if not root.exists():
        continue
    for file in root.rglob("*"):
        if file.is_file() and file.suffix in (".qml", ".js"):
            out = target / file.relative_to(source)
            out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(file, out)

for directory in sorted((p for p in target.rglob("*") if p.is_dir()), reverse=True):
    qmls = sorted(p for p in directory.glob("*.qml") if p.stem[:1].isupper())
    if not qmls:
        continue
    lines = []
    for path in qmls:
        text = path.read_text(errors="ignore")
        singleton = "pragma Singleton" in text or "pragma singleton" in text
        lines.append(f"{'singleton ' if singleton else ''}{path.stem} 1.0 {path.name}")
    (directory / "qmldir").write_text("\n".join(lines) + "\n")
PY

QMLINT="${QMLINT:-/usr/lib64/qt6/bin/qmllint}"
[[ -x "$QMLINT" ]] || QMLINT="qmllint"
IMPORTS=(-I "$MODULES" -I "/usr/share/dux-qt-base/qml" -I "/usr/lib64/qt6/qml")

if (($#)); then
    exec "$QMLINT" "${IMPORTS[@]}" "$@"
fi

mapfile -d '' FILES < <(find "$PLUGIN_ROOT" -name '*.qml' -print0)
exec "$QMLINT" "${IMPORTS[@]}" "${FILES[@]}"
