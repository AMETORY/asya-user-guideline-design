# Design: asya-user-guideline

Tanggal: 2026-11-30

## Intent & why

User ingin punya satu skill yang bisa dipanggil berulang untuk membuat panduan pengguna aplikasi ASYA: membaca dokumentasi/flow yang sudah ada, mengambil tangkapan layar menu/button/jendela, menyusunnya jadi satu dokumen Markdown, lalu mengekspor ke PDF/DOCX. Skill ini adalah orkestrator, bukan pengganti skill-source; ia mengorkestrasi skill yang sudah terpasang dan gagal cepat bila dependency belum ada.

## Goals

- Satu perintah menghasilkan `user-guide.md` + `user-guide.docx` + `user-guide.pdf`.
- Cakupan bisa dibatasi per modul lewat argumen; default semua modul.
- Semua konten Bahasa Indonesia.
- Dependency dicek di awal; bila kurang, skill berhenti dengan daftar perintah install yang siap copy.

## Non-goals

- Install dependency otomatis (user memilih fail-fast).
- Rekam video (ui-demo hanya disebut sebagai opsional, bukan required).
- Mengubah kode aplikasi atau deploy.
- Terjemahan bahasa lain.

## Anti-goals (yang membuat skill gagal walau teknis jalan)

- Panduan generik tanpa screenshot nyata dari aplikasi yang berjalan.
- Skill diam-diam melompati dependency yang hilang.
- Markdown yang tidak bisa diekspor karena path gambar relatif rusak.

## Constraints

- Skill ditempatkan di repo baru `/Users/ametsuramet/AMETORY/PRODUCT/asya-user-guideline-design` (remote: `git@github.com:AMETORY/asya-user-guideline-design.git`).
- Format skill: `SKILL.md` + file pendukung; kompatibel dengan OpenCode (`~/.config/opencode/skills`) dan alias `~/.agents/skills`, `~/.claude/skills`, serta `.agents/skills` di project.
- `genoffice` TIDAK terinstal di mesin ini (`~/.genoffice/launcher` menunjuk ke app yang tidak ada). Jangan dijadikan dependency required.
- Export memakai `pandoc` 3.3 (docx) + skill `markdown-to-pdf` (PDF, dependency npm `md-to-pdf` sudah terpasang, engine `wkhtmltopdf` tersedia di `/usr/local/bin/wkhtmltopdf`).
- `gh` belum login; publish ke GitHub menunggu `gh auth login` dari user.
- Aplikasi target default `http://localhost:5189` (bisa dioverride lewat argumen).
- Tool capture bersifat runtime (MCP `browse`/`browser`/`playwright`), tidak bisa dicek skrip shell — dicek di dalam SKILL.md sebelum fase capture.

## Approaches

1. **SKILL.md saja** — pengecekan dependency berupa prose. Paling ringan tapi tidak deterministik.
2. **SKILL.md + skrip + template** — `scripts/check-deps.sh` memberi hasil FOUND/MISSING + perintah install + exit 1; `templates/guide.md` menjaga struktur panduan; README untuk install & usage. **Dipilih user.**
3. **SKILL.md + modul per fase** — `references/{discover,capture,compile,export}.md` dimuat per fase. Hemat konteks untuk panduan besar, tapi lebih banyak file.

Pilihan 2 dipakai karena fail-fast butuh hasil yang bisa diuji, bukan sekadar instruksi. Fase-fase dari opsi 3 disimpan sebagai `references/` opsional kalau panduan membengkak.

## Design (keputusan yang sudah dibuat)

### Struktur repo

```
asya-user-guideline/
├── SKILL.md                    # orkestrator, 6 langkah
├── scripts/check-deps.sh       # preflight deterministik
├── templates/guide.md          # template 1 modul
├── README.md                   # install + usage + dependency matrix
└── docs/superpowers/specs/2026-11-30-asya-user-guideline-design.md
```

### Alur SKILL.md (6 langkah)

1. **Parse argumen** — `scope` (`all` | daftar modul dipisah koma), `app_url` (default `http://localhost:5189`), `out` (default `<target>/docs/user-guide`), `format` (`md` | `docx` | `pdf` | `all`, default `all`).
2. **Preflight** — jalankan `scripts/check-deps.sh`; jika exit 1, tampilkan tabel MISSING + perintah `npx skills add … -g -y`, lalu berhenti. Cek tool capture (browse/browser/playwright) secara runtime; jika tidak ada, berhenti dengan pesan.
3. **Discover** — baca `docs/`, `graphify-out/GRAPH_REPORT.md` bila ada, dan/atau GitNexus untuk memetakan modul → route → komponen. Hasil: daftar modul + layar yang akan dicapture, ditulis ke `<out>/guide-plan.md`.
4. **Capture** — untuk tiap layar, buka `app_url`, screenshot menu/button/jendela ke `<out>/assets/<modul>/<layar>.png`, catat caption dan langkah klik. Path gambar relatif terhadap `<out>`.
5. **Compile** — isi `templates/guide.md` per modul, gabungkan jadi `<out>/user-guide.md` dengan Daftar Isi.
6. **Export** — `pandoc user-guide.md -o user-guide.docx`; PDF via skill `markdown-to-pdf` (`node <skill>/scripts/convert.cjs --input ... --output ...`), fallback `pandoc ... -o ...pdf` memakai `wkhtmltopdf`. Jika `genoffice` tersedia di masa depan, boleh dipakai sebagai alternatif. Verifikasi file ada sebelum klaim selesai.

### check-deps.sh

- Cari tiap skill di `$HOME/.config/opencode/skills`, `$HOME/.agents/skills`, `$HOME/.claude/skills`, `$PWD/.agents/skills`, `$PWD/.config/opencode/skills`.
- Required: `markdown-to-pdf` (plus `node_modules/md-to-pdf` terpasang), `pandoc` di PATH, PDF engine (`wkhtmltopdf` atau `weasyprint`), minimal satu skill penulis (`technical-writer` atau `article-writing` atau subagent `document-generator`), minimal satu skill capture/docs (`browser-qa` atau `ui-demo` atau `code-tour`).
- Opsional: `genoffice` (jika tersedia), `graphify`, `code-tour`, `ui-demo`.
- Output: tabel `SKILL | STATUS | PATH | INSTALL`, exit 1 bila ada required yang MISSING. Tidak pernah menjalankan install.

### Template guide.md

Placeholder: `{{MODULE}}`, `{{TUJUAN}}`, `{{PRASYARAT}}`, `{{LANGKAH}}` (daftar bernomor, satu aksi per langkah), `{{SCREENSHOT}}` (pathrelatif + caption), `{{CATATAN}}`.

### README.md

Cara pasang (copy/symlink SKILL.md ke skills directory), contoh invoke, matrix dependency + perintah install, struktur output, dan catatan fail-fast.

## Yang diserahkan ke builder

- Nama file screenshot & konvensi slug modul (huruf kecil, dash).
- Path absolut ke `scripts/convert.cjs` dari skill `markdown-to-pdf` (ditemukan saat runtime, bukan hardcode).
- Apakah `guide-plan.md` ikut diekspor ke PDF (default: tidak).

## Amendment 2026-11-30 — generik untuk proyek lain

Nama skill tetap `asya-user-guideline` sebagai branding. Perilaku jadi generik:

- `description` tidak menyebut ASYA agar terpicu untuk proyek apa pun; branding hanya di `name`.
- Argumen baru `app` (default `ASYA`, judul panduan) dan `lang` (`id`|`en`).
- `app_url` default `http://localhost:5189` hanya untuk `app=ASYA`. Untuk proyek lain tanpa `app_url`, skill menanyakan satu pertanyaan singkat sebelum lanjut.
- Discover mendeteksi stack dari marker (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `*.csproj`, `pubspec.yaml`) dan membaca `AGENTS.md`/`CLAUDE.md` bila ada; tidak mengasumsikan React.
- Compile mengikuti `lang` untuk seluruh teks/header; judul memakai `app`.

Diverifikasi dengan `tests/skill_test.sh` (RED sebelum edit, GREEN sesudah) + suite 4/4.

## Amendment 2026-11-30 — HTTP catalog

Skill dipindah ke `asya-user-guideline/` sebagai satu sumber kebenaran. `index.json` di root repo berisi manifest katalog OpenCode (`name`, `version`, `files` relatif terhadap direktori entry). Basis URL: `https://raw.githubusercontent.com/AMETORY/asya-user-guideline-design/main/`.

Dokumentasi OpenCode: katalog membaca `index.json` dari base URL, mengunduh tiap file dari `<base>/<name>/<file>`, dan hanya me-refresh cache bila `version` berubah. Tests tetap di root repo (bukan bagian katalog). `tests/catalog_test.sh` memvalidasi manifest dan keberadaan file.

## Amendment 2026-11-30 — penamaan per request

Argumen `name` menentukan prefix unik semua artefak. Default: slug `<app>-<scope>`. File hasil: `<name>-guide-plan.md`, `<name>-user-guide.{md,docx,pdf}`, dan aset di `assets/<name>/<slug-modul>/<slug-layar>.png`. Tidak ada file generik `user-guide.md` lagi. Katalog `index.json` naik ke version `2` agar cache OpenCode me-refresh. Diuji `tests/naming_test.sh`.

## Verification

1. Baseline: jalankan skenario "buat panduan modul Payroll" dengan subagent **tanpa** skill → catat kebiasaan buruk (tidak cek dependency, screenshot tidak konsisten).
2. Pasang skill, jalankan skenario sama → subagent mengikuti 6 langkah & preflight.
3. Uji `check-deps.sh` dengan dependency sengaja dihapus dari PATH → exit 1 + pesan install benar.
4. Uji export: markdown contoh → docx via pandoc & pdf via `markdown-to-pdf`; kedua file ada di disk.
5. Uji publish: dengan `gh auth login` aktif, `gh repo create AMETORY/asya-user-guideline-design --public --source=. --remote=origin --push` berhasil.
