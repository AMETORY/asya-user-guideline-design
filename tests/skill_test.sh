#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILL="$ROOT/asya-user-guideline/SKILL.md"
README="$ROOT/README.md"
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

# Branding tetap di name, description harus generik
desc="$(grep '^description:' "$SKILL")"
case "$desc" in
  *ASYA*) fail "description masih menyebut ASYA, skill tidak terpicu untuk proyek lain" ;;
esac
grep -qi 'aplikasi web apa pun\|proyek apa pun\|any project' "$SKILL" || fail "tidak ada pernyataan skill bisa dipakai proyek apa pun"

# Argumen baru: app & lang
grep -q '`app=' "$SKILL" || fail "argumen app tidak ada"
grep -q '`lang=' "$SKILL" || fail "argumen lang tidak ada"
grep -qi 'app_url.*tidak diberikan\|tanpa app_url' "$SKILL" || fail "tidak ada aturan tanya app_url untuk proyek non-ASYA"

# Deteksi stack generik
for marker in package.json pyproject.toml go.mod; do
  grep -q "$marker" "$SKILL" || fail "marker stack $marker tidak disebut"
done

# README ikut generik
grep -q '`app=' "$README" || fail "README tidak mendokumentasikan argumen app"
grep -qi 'proyek lain\|proyek apa pun' "$README" || fail "README tidak menyebut dukungan proyek lain"

echo "PASS: skill_test"
