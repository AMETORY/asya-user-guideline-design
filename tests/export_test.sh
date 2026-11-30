#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILL="$ROOT/asya-user-guideline/SKILL.md"
README="$ROOT/README.md"
fail() { echo "FAIL: $*" >&2; exit 1; }

# (a) dokumentasi harus menyertakan --resource-path agar path gambar relatif tidak hilang
grep -q -- '--resource-path=<out>' "$SKILL" || fail "SKILL.md tidak pakai --resource-path=<out>"
grep -q -- '--resource-path=<out>' "$README" || fail "README.md tidak pakai --resource-path=<out>"

# (b) integrasi: gambar harus embedded walau pandoc dijalankan dari cwd lain
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/out/assets/payroll"
printf 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==' | base64 -d > "$WORK/out/assets/payroll/halaman-payroll.png"
cat > "$WORK/out/user-guide.md" <<'EOF'
# Payroll

## Langkah

1. Buka menu Payroll.

## Tangkapan Layar

![Halaman Payroll](assets/payroll/halaman-payroll.png)
EOF

(cd /tmp && pandoc --resource-path="$WORK/out" "$WORK/out/user-guide.md" -o "$WORK/out/user-guide.docx") || fail "pandoc gagal"
unzip -l "$WORK/out/user-guide.docx" | grep -q 'word/media' || fail "DOCX tidak berisi gambar embedded"

echo "PASS: export_test"
