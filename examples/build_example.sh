#!/usr/bin/env bash
# Rebuilds examples/studio-nas-art from a small synthetic tree with the current measure-art, so the example always
# matches the current version. Everything here is invented. Usage: bash examples/build_example.sh
set -euo pipefail
PY="${PY:-python3}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
R="$WORK/studio-nas"
"$PY" - "$R" <<'PYB'
import os, sys, pathlib
r = pathlib.Path(sys.argv[1])
psd = b"8BPS\x00\x01\x00\x00\x00\x00\x00\x00\x00\x03\x00\x00\x04\x00\x00\x00\x08\x00\x00\x08\x00\x03"
files = []
for i in range(12):
    files.append((f"Characters/hero{i:02d}_v{1 + i % 3}.psd", psd + os.urandom(40 + i)))
    files.append((f"Characters/hero{i:02d}.png", b"\x89PNG" + os.urandom(30 + i)))
for i in range(8):
    files.append((f"Props/prop{i:02d}.blend", b"BLENDER-v300" + os.urandom(20 + i)))
    files.append((f"Props/prop{i:02d}.fbx", b"Kaydara FBX Binary  \x00\x1a\x00" + os.urandom(20 + i)))
files.append(("Game/ProjectSettings/ProjectVersion.txt", b"m_EditorVersion: 2021.3.5f1\n"))
for i in range(6):
    files.append((f"Game/Assets/Art/tex{i:02d}.png", b"\x89PNG" + os.urandom(25 + i)))
files.append(("Game/Assets/Main.unity", b"%YAML scene"))
for i, (rel, data) in enumerate(files):
    p = r / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(data)
    t = 1_500_000_000 + i * 2_600_000  # spread across 2017-2022
    os.utime(p, (t, t))
PYB
OUT="$HERE/examples/studio-nas-art"
rm -rf "$OUT/.state" "$OUT/measure.json" "$OUT/report.md"
"$PY" "$HERE/scripts/measure_art.py" "$R" --out "$OUT" --label studio-nas-art >/dev/null 2>&1
[ -n "${NO_DREAM:-}" ] || "$PY" "$HERE/scripts/add_dream.py" "$OUT/dream.txt" --out "$OUT" >/dev/null
rm -rf "$OUT/.state"
echo "rebuilt $OUT"
