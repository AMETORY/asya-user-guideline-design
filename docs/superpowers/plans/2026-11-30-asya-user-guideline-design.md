# asya-user-guideline-design Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Buat skill `asya-user-guideline` di repo baru yang mengorkestrasi pembuatan panduan pengguna ASYA dari docs + screenshot UI menjadi Markdown, DOCX, dan PDF, dengan preflight fail-fast.

**Architecture:** Satu `SKILL.md` sebagai orkestrator 6 langkah, satu skrip shell deterministik untuk preflight dependency, satu template Markdown per modul, dan README. Tidak ada kode aplikasi; seluruh logika adalah instruksi agent plus skrip pengecekan.

**Tech Stack:** Bash, Markdown, pandoc 3.3, skill `markdown-to-pdf` (`md-to-pdf` + `gray-matter`), Git/gh CLI.

**Spec:** `docs/superpowers/specs/2026-11-30-asya-user-guideline-design.md`

## Global Constraints

- Repo lokal: `/Users/ametsuramet/AMETORY/PRODUCT/asya-user-guideline-design`
- Remote: `git@github.com:AMETORY/asya-user-guideline-design.git`
- Bahasa output: Bahasa Indonesia.
- `genoffice` TIDAK required (app tidak terinstal; launcher stale).
- Required: `markdown-to-pdf` + `node_modules/md-to-pdf`, `pandoc`, `wkhtmltopdf` atau `weasyprint`, satu skill penulis, satu skill capture/docs.
- Preflight TIDAK boleh menginstal apa pun; hanya mencetak perintah install dan exit 1.
- Tool capture dicek saat runtime di SKILL.md (bukan oleh skrip shell).
- `guide-plan.md` tidak ikut diekspor.
- Slug modul: huruf kecil + dash.
- Publish menunggu `gh auth login` dari user (tidak ada token di environment).

## Review Focus

- `genoffice` tidak ada → preflight must not mark it required. Test: Task 2 fake roots tanpa genoffice tetap exit 0.
- `gh` belum login → publish harus berhenti dengan instruksi login, bukan error git aspirasi. Test: Task 5 langkah publish.
- Path screenshot relatif → guide tetap valid saat diekspor dari cwd lain. Test: Task 5 export dari direktori berbeda.
- Argumen `scope` berkoma → tiap modul jadi slug lowercase-dash. Test: Task 4 static check + Task 5 sample.
- Tool capture tidak tersedia → SKILL.md berhenti sebelum capture, bukan menghasilkan guide tanpa screenshot. Test: Task 5 verifikasi subagent.

---

### Task 1: Init repo & README

**Files:**
- Create: `README.md`
- Existing: `docs/superpowers/specs/2026-11-30-asya-user-guideline-design.md`

**Interfaces:**
- Produces: repo git dengan README berisi install path, contoh invoke, dependency matrix, struktur output.

- [ ] **Step 1: Init git di direktori repo**

Run: `git -C /Users/ametsuramet/AMETORY/PRODUCT/asya-user-guideline-design init -b main`
Expected: `.git/` terbuat, branch `main`.

- [ ] **Step 2: Tulis `README.md`**

Isi: nama skill, cara pasang (copy/symlink `SKILL.md` ke `~/.config/opencode/skills/asya-user-guideline/` atau `~/.agents/skills/...`), contoh invoke dengan 4 argumen (`scope`, `app_url`, `out`, `format`), tabel dependency (required/opsional + perintah `npx skills add … -g -y`), struktur output `<out>/{guide-plan.md,user-guide.md,user-guide.docx,user-guide.pdf,assets/<modul>/}`, dan catatan fail-fast + `gh auth login` untuk publish.

- [ ] **Step 3: Verifikasi**

Run: `test -f README.md && test -f docs/superpowers/specs/2026-11-30-asya-user-guideline-design.md && git status --short`
Expected: kedua file ada, terdaftar untracked.

- [ ] **Step 4: Commit**

```bash
git add README.md docs/ && git commit -m "docs: init asya-user-guideline design and README"
```

### Task 2: Preflight `check-deps.sh` + test

**Files:**
- Create: `scripts/check-deps.sh`
- Create: `tests/check-deps_test.sh`

**Interfaces:**
- Consumes: `SKILLS_ROOTS` (env, colon-separated, default `$HOME/.config/opencode/skills:$HOME/.agents/skills:$HOME/.claude/skills:$PWD/.agents/skills:$PWD/.config/opencode/skills`).
- Produces: exit `0` bila semua required ada, `1` bila ada yang missing; stdout format `SKILL|STATUS|PATH|INSTALL`.

- [ ] **Step 1: Tulis test gagal**

`tests/check-deps_test.sh` dengan dua kasus:
- Kasus A: `SKILLS_ROOTS` pointing ke temp dir kosong + `PATH` tanpa `pandoc` → jalankan skrip, assert exit 1 dan output mengandung `MISSING` serta `npx skills add`.
- Kasus B: temp root berisi fake `markdown-to-pdf/SKILL.md`, `markdown-to-pdf/node_modules/md-to-pdf/`, `technical-writer/SKILL.md`, `browser-qa/SKILL.md`; temp `bin/` berisi stub `pandoc` dan `wkhtmltopdf`; `PATH` diprefix bin itu → assert exit 0 dan tidak ada `MISSING`.

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run: `bash tests/check-deps_test.sh`
Expected: FAIL (`scripts/check-deps.sh`: No such file).

- [ ] **Step 3: Implementasi `scripts/check-deps.sh`**

Shell script dengan `set -u`, minimal output, tidak pernah menjalankan `npx`/`npm`/`brew`. Cek: (a) tiap skill required/opsional di `SKILLS_ROOTS`, (b) binary `pandoc` via `command -v`, (c) PDF engine `wkhtmltopdf` atau `weasyprint`, (d) `markdown-to-pdf/node_modules/md-to-pdf` harus ada saat skill ditemukan. Cetak baris `NAMA|FOUND|path|-` atau `NAMA|MISSING|-|perintah install`. Exit 1 bila required missing. Jangan jadikan `genoffice` required.

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run: `bash tests/check-deps_test.sh`
Expected: PASS (dua kasus).

- [ ] **Step 5: Commit**

```bash
git add scripts/ tests/ && git commit -m "feat: add fail-fast dependency preflight"
```

### Task 3: Template `guide.md`

**Files:**
- Create: `templates/guide.md`

**Interfaces:**
- Consumes: tidak ada.
- Produces: file template dengan placeholder `{{MODULE}}`, `{{TUJUAN}}`, `{{PRASYARAT}}`, `{{LANGKAH}}`, `{{SCREENSHOT}}`, `{{CATATAN}}`.

- [ ] **Step 1: Tulis test gagal**

Tambahkan `tests/template_test.sh`: assert keenam placeholder hadir tepat satu kali dan tidak ada placeholder lain (`grep -o '{{[A-Z_]*}}'` hasilnya persis 6 nama).

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run: `bash tests/template_test.sh`
Expected: FAIL (file belum ada).

- [ ] **Step 3: Tulis template**

Struktur: `# {{MODULE}}`, `## Tujuan`, `## Prasyarat`, `## Langkah` (petunjuk satu aksi per nomor), `## Tangkapan Layar` (path relatif + caption), `## Catatan`. Semua teks Bahasa Indonesia.

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run: `bash tests/template_test.sh`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add templates/ tests/template_test.sh && git commit -m "feat: add module guide template"
```

### Task 4: `SKILL.md` orkestrator

**Files:**
- Create: `SKILL.md`

**Interfaces:**
- Consumes: `scripts/check-deps.sh` (Task 2), `templates/guide.md` (Task 3).
- Produces: skill yang bisa dipanggil agent dengan argumen `scope`, `app_url`, `out`, `format`.

- [ ] **Step 1: Tulis test gagal**

Tambahkan `tests/skill_test.sh`: assert `SKILL.md` punya frontmatter `name: asya-user-guideline`, memuat 6 header langkah bernomor, menyertakan `scripts/check-deps.sh`, kata `berhenti` untuk dependency missing, tidak memuat perintah instal otomatis di luar konteks pesan, dan menyebut fallback tool capture `browse`/`browser`/`playwright`.

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run: `bash tests/skill_test.sh`
Expected: FAIL.

- [ ] **Step 3: Tulis `SKILL.md`**

Frontmatter `name` + `description` dengan trigger kata (panduan pengguna, user guide, dokumentasi aplikasi, screenshot). Isi: 6 langkah persis seperti spec — parse argumen dengan default `scope=all`, `app_url=http://localhost:5189`, `out=<target>/docs/user-guide`, `format=all`; preflight via `scripts/check-deps.sh` (exit 1 → tampilkan MISSING + perintah install lalu berhenti; cek tool capture secara runtime); Discover baca `docs/`, `graphify-out/GRAPH_REPORT.md`, GitNexus → `<out>/guide-plan.md`; Capture screenshot ke `<out>/assets/<slug-modul>/<slug-layar>.png` dengan caption; Compile pakai template → `<out>/user-guide.md` + Daftar Isi; Export `pandoc -t docx` dan skill `markdown-to-pdf` (fallback pandoc+wkhtmltopdf), verifikasi file ada. Aturan gaya respons mengikuti AGENTS.md project target (jawaban pertama di baris pertama, daftar ≤5).

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run: `bash tests/skill_test.sh`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add SKILL.md tests/skill_test.sh && git commit -m "feat: add asya-user-guideline orchestrator skill"
```

### Task 5: Verifikasi end-to-end & publish

**Files:**
- Modify: tidak ada file produksi; artifacts di `/tmp/asya-guide-smoke/`.

**Interfaces:**
- Consumes: semua task sebelumnya.
- Produces: bukti eksekusi DOCX + PDF + hasil publish.

- [ ] **Step 1: Jalankan preflight nyata**

Run: `bash scripts/check-deps.sh`
Expected: exit 0 di mesin ini; `genoffice` tidak muncul sebagai MISSING required.

- [ ] **Step 2: Smoke export**

Buat `/tmp/asya-guide-smoke/user-guide.md` dari template yang sudah diisi contoh 1 modul + path screenshot relatif (PNG asli); jalankan `pandoc --resource-path=/tmp/asya-guide-smoke /tmp/asya-guide-smoke/user-guide.md -o /tmp/asya-guide-smoke/user-guide.docx` dari cwd lain; jalankan converter PDF skill; assert kedua file ada, nonzero size, dan `unzip -l user-guide.docx | grep word/media` menemukan gambar embedded.

- [ ] **Step 3: Verifikasi kepatuhan skill dengan subagent**

Dispatch subagent `general` dengan prompt: "Buat panduan pengguna modul Payroll aplikasi ASYA" dengan SKILL.md terpasang. Expected: subagent menjalankan preflight lebih dulu, tidak menginstal dependency, dan tidak mengklaim selesai tanpa file DOCX/PDF. Catat penyimpangan.

- [ ] **Step 4: Commit akhir**

```bash
git add -A && git commit -m "test: verify guide export pipeline"
```

- [ ] **Step 5: Publish (butuh user)**

Cek `gh auth status`; jika belum login, berhenti dengan instruksi `gh auth login`. Setelah login:
`gh repo create AMETORY/asya-user-guideline-design --public --source=. --remote=origin --push`
Expected: repo publik dibuat, `main` ter-push.
