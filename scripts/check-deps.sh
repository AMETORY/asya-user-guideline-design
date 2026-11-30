#!/usr/bin/env bash
# Preflight dependency untuk skill asya-user-guideline.
# Hanya melaporkan; TIDAK pernah menginstal apa pun.
set -u

DEFAULT_ROOTS="$HOME/.config/opencode/skills:$HOME/.agents/skills:$HOME/.claude/skills:$PWD/.agents/skills:$PWD/.config/opencode/skills"
ROOTS="${SKILLS_ROOTS:-$DEFAULT_ROOTS}"

missing=0

find_skill() {
  local name="$1" root
  IFS=':' read -r -a roots <<< "$ROOTS"
  for root in "${roots[@]}"; do
    [ -n "$root" ] || continue
    if [ -f "$root/$name/SKILL.md" ] || [ -f "$root/$name.md" ]; then
      echo "$root/$name"
      return 0
    fi
  done
  return 1
}

report_skill() {
  local name="$1" required="$2" install="$3"
  local path
  if path="$(find_skill "$name")"; then
    if [ "$name" = "markdown-to-pdf" ] && [ ! -d "$path/node_modules/md-to-pdf" ]; then
      printf '%s|MISSING|-|%s\n' "$name" "npm install (di $path)"
      [ "$required" = "yes" ] && missing=1
      return
    fi
    printf '%s|FOUND|%s|-\n' "$name" "$path"
  else
    printf '%s|MISSING|-|%s\n' "$name" "$install"
    [ "$required" = "yes" ] && missing=1
  fi
}

report_binary() {
  local name="$1" required="$2" install="$3"
  local path
  if path="$(command -v "$name" 2>/dev/null)"; then
    printf '%s|FOUND|%s|-\n' "$name" "$path"
  else
    printf '%s|MISSING|-|%s\n' "$name" "$install"
    [ "$required" = "yes" ] && missing=1
  fi
}

# Required skills
report_skill "markdown-to-pdf" yes "npx skills add anthropics/skills@markdown-to-pdf -g -y"
report_skill "technical-writer" no "npx skills add <owner>/<repo>@technical-writer -g -y || npx skills add <owner>/<repo>@article-writing -g -y"
if ! find_skill "technical-writer" >/dev/null && ! find_skill "article-writing" >/dev/null && ! find_skill "document-generator" >/dev/null; then
  printf '%s|MISSING|-|%s\n' "writer-group" "npx skills add <owner>/<repo>@technical-writer -g -y"
  missing=1
else
  printf '%s|FOUND|-|-\n' "writer-group"
fi

report_skill "browser-qa" no "npx skills add <owner>/<repo>@browser-qa -g -y || npx skills add <owner>/<repo>@ui-demo -g -y || npx skills add <owner>/<repo>@code-tour -g -y"
if ! find_skill "browser-qa" >/dev/null && ! find_skill "ui-demo" >/dev/null && ! find_skill "code-tour" >/dev/null; then
  printf '%s|MISSING|-|%s\n' "capture-group" "npx skills add <owner>/<repo>@browser-qa -g -y"
  missing=1
fi

# Required binaries
report_binary "pandoc" yes "brew install pandoc"
if command -v wkhtmltopdf >/dev/null 2>&1; then
  printf '%s|FOUND|%s|-\n' "pdf-engine" "$(command -v wkhtmltopdf)"
elif command -v weasyprint >/dev/null 2>&1; then
  printf '%s|FOUND|%s|-\n' "pdf-engine" "$(command -v weasyprint)"
else
  printf '%s|MISSING|-|%s\n' "pdf-engine" "brew install wkhtmltopdf"
  missing=1
fi

# Opsional (genoffice sengaja tidak required)
report_skill "genoffice" no "buka https://genoffice.app lalu jalankan genoffice skill install"
report_skill "graphify" no "npx skills add <owner>/<repo>@graphify -g -y"
report_skill "ui-demo" no "npx skills add <owner>/<repo>@ui-demo -g -y"

[ "$missing" -eq 0 ] && exit 0
exit 1
