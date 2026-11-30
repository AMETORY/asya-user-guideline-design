#!/usr/bin/env bash
set -u
TEMPLATE="$(cd "$(dirname "$0")/.." && pwd)/asya-user-guideline/templates/guide.md"
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$TEMPLATE" ] || fail "templates/guide.md belum ada"

for p in MODULE TUJUAN PRASYARAT LANGKAH SCREENSHOT CATATAN; do
  n="$(grep -o "{{${p}}}" "$TEMPLATE" | wc -l | tr -d ' ')"
  [ "$n" = "1" ] || fail "placeholder {{$p}} muncul $n kali, ingin 1"
done

found="$(grep -o '{{[A-Z_]*}}' "$TEMPLATE" | sort -u | tr '\n' ' ')"
want="{{CATATAN}} {{LANGKAH}} {{MODULE}} {{PRASYARAT}} {{SCREENSHOT}} {{TUJUAN}} "
[ "$found" = "$want" ] || fail "placeholder tidak persis enam: $found"

echo "PASS: template_test"
