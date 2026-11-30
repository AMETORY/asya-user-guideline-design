#!/usr/bin/env bash
set -u

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/asya-user-guideline/scripts/check-deps.sh"
ROOT_TEST="$(mktemp -d)"
trap 'rm -rf "$ROOT_TEST"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }

# Kasus A: semua dependency kosong -> exit 1, pesan MISSING + npx skills add
empty_root="$ROOT_TEST/empty"
mkdir -p "$empty_root"
out="$(env SKILLS_ROOTS="$empty_root" PATH="/usr/bin:/bin" bash "$SCRIPT" 2>&1)"
code=$?
[ "$code" -eq 1 ] || fail "Kasus A exit=$code, ingin 1"
echo "$out" | grep -q 'MISSING' || fail "Kasus A tidak mencetak MISSING"
echo "$out" | grep -q 'npx skills add' || fail "Kasus A tidak mencetak perintah install"

# Kasus B: dependency lengkap -> exit 0, tanpa MISSING
good_root="$ROOT_TEST/good"
bin="$ROOT_TEST/bin"
mkdir -p "$good_root/markdown-to-pdf/node_modules/md-to-pdf" \
         "$good_root/technical-writer" "$good_root/browser-qa" "$bin"
echo "name: markdown-to-pdf" > "$good_root/markdown-to-pdf/SKILL.md"
echo "name: technical-writer" > "$good_root/technical-writer/SKILL.md"
echo "name: browser-qa" > "$good_root/browser-qa/SKILL.md"
printf '#!/bin/sh\nexit 0\n' > "$bin/pandoc"
printf '#!/bin/sh\nexit 0\n' > "$bin/wkhtmltopdf"
chmod +x "$bin/pandoc" "$bin/wkhtmltopdf"

out="$(env SKILLS_ROOTS="$good_root" PATH="$bin:/usr/bin:/bin" bash "$SCRIPT" 2>&1)"
code=$?
[ "$code" -eq 0 ] || fail "Kasus B exit=$code, ingin 0 (output: $out)"
for req in markdown-to-pdf writer-group capture-group pandoc pdf-engine; do
  echo "$out" | grep -E "^${req}\|MISSING" && fail "Kasus B required $req MISSING: $out"
done

echo "PASS: check-deps_test"
