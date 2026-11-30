#!/usr/bin/env bash
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)/SKILL.md"
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$SKILL" ] || fail "SKILL.md belum ada"

grep -q '^name: asya-user-guideline$' "$SKILL" || fail "frontmatter name salah"
grep -q '^description:' "$SKILL" || fail "frontmatter description hilang"

for n in 1 2 3 4 5 6; do
  grep -qE "^## Langkah ${n}\." "$SKILL" || fail "Langkah $n hilang"
done

grep -q 'scripts/check-deps.sh' "$SKILL" || fail "preflight tidak disebut"
grep -qi 'berhenti' "$SKILL" || fail "instruksi berhenti saat dependency missing tidak ada"
grep -q 'browse' "$SKILL" && grep -q 'browser' "$SKILL" && grep -q 'playwright' "$SKILL" || fail "fallback tool capture tidak disebut"

if grep -qE 'npx skills add .* -g -y' "$SKILL"; then
  # hanya boleh muncul sebagai teks pesan, bukan baris perintah yang dieksekusi
  grep -q 'perintah install' "$SKILL" || fail "perintah install tidak dibingkai sebagai pesan"
fi

echo "PASS: skill_test"
