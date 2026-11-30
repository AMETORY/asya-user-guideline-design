#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INDEX="$ROOT/index.json"
SKILL_DIR="$ROOT/asya-user-guideline"
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$INDEX" ] || fail "index.json belum ada"
[ -f "$SKILL_DIR/SKILL.md" ] || fail "asya-user-guideline/SKILL.md belum ada"

python3 - "$INDEX" <<'PY' || fail "index.json tidak valid"
import json, sys
data = json.load(open(sys.argv[1]))
skills = data["skills"]
assert len(skills) == 1, skills
entry = skills[0]
assert entry["name"] == "asya-user-guideline", entry
assert str(entry["version"]).isdigit(), entry
for f in ("SKILL.md", "scripts/check-deps.sh", "templates/guide.md"):
    assert f in entry["files"], f
PY

files="$(python3 -c 'import json,sys; print("\n".join(json.load(open(sys.argv[1]))["skills"][0]["files"]))' "$INDEX")"
while IFS= read -r f; do
  [ -n "$f" ] || continue
  [ -f "$SKILL_DIR/$f" ] || fail "file dalam manifest tidak ada: $f"
done <<< "$files"

# Satu sumber kebenaran: tidak boleh ada SKILL.md duplikat di root
[ ! -f "$ROOT/SKILL.md" ] || fail "SKILL.md masih ada di root (duplikat dengan catalog)"

echo "PASS: catalog_test"
