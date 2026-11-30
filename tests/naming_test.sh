#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILL="$ROOT/asya-user-guideline/SKILL.md"
README="$ROOT/README.md"
INDEX="$ROOT/index.json"
fail() { echo "FAIL: $*" >&2; exit 1; }

# Argumen name wajib ada dan menjadi prefix semua artefak
grep -q '`name=' "$SKILL" || fail "argumen name belum ada di SKILL.md"
grep -q '<name>-user-guide.md' "$SKILL" || fail "SKILL.md tidak memakai <name>-user-guide.md"
grep -q '<name>-guide-plan.md' "$SKILL" || fail "SKILL.md tidak memakai <name>-guide-plan.md"
grep -q 'assets/<name>/' "$SKILL" || fail "SKILL.md tidak memakai assets/<name>/"
grep -q '<name>-user-guide.md' "$README" || fail "README tidak mendokumentasikan penamaan per request"

# Katalog harus naik versi karena file skill berubah
v="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["skills"][0]["version"])' "$INDEX")"
[ "$v" = "2" ] || fail "version index.json masih $v, ingin 2"

echo "PASS: naming_test"
