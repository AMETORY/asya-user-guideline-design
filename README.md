# asya-user-guideline

Skill OpenCode untuk membuat panduan pengguna aplikasi ASYA secara otomatis: membaca dokumentasi dan alur fitur, mengambil tangkapan layar menu/button/jendela, menyusunnya jadi satu dokumen Markdown, lalu mengekspor ke DOCX dan PDF.

## Cara Install

Skill ini bersifat orkestrator. Pasang `SKILL.md` ke salah satu direktori skill yang dikenali agent:

```bash
# OpenCode
mkdir -p ~/.config/opencode/skills/asya-user-guideline
cp SKILL.md ~/.config/opencode/skills/asya-user-guideline/SKILL.md
cp -R scripts templates ~/.config/opencode/skills/asya-user-guideline/

# Alias lintas runtime (Claude Code / Codex / Gemini)
mkdir -p ~/.agents/skills/asya-user-guideline
ln -s ~/.config/opencode/skills/asya-user-guideline ~/.agents/skills/asya-user-guideline
```

Atau tautkan langsung dari repo ini (mudah di-update):

```bash
ln -s <path-repo-ini> ~/.config/opencode/skills/asya-user-guideline
```

Verifikasi:

```bash
bash scripts/check-deps.sh
```

Skrip hanya **melaporkan** dependency yang hilang dan perintah installnya — tidak pernah menginstal apa pun. Keluar kode `1` bila ada dependency wajib yang kurang.

## Cara Pakai

Nama skill tetap `asya-user-guideline` sebagai branding, tetapi skill ini bisa dipakai untuk **proyek apa pun**. Panggil dengan argumen:

```
/asya-user-guideline app=ASYA scope=all app_url=http://localhost:5189 out=./docs/user-guide format=all lang=id
```

| Argumen | Default | Keterangan |
|---|---|---|
| `app` | `ASYA` | Nama aplikasi untuk judul panduan; ganti untuk proyek lain |
| `app_url` | `http://localhost:5189` | URL aplikasi yang akan dicapture. Default hanya untuk `app=ASYA`; untuk proyek lain wajib diisi (skill akan bertanya bila kosong) |
| `scope` | `all` | `all` atau daftar modul dipisah koma, mis. `payroll,crm,inventory` |
| `out` | `./docs/user-guide` | Direktori output |
| `format` | `all` | `md`, `docx`, `pdf`, atau `all` |
| `lang` | `id` | `id` = Bahasa Indonesia, `en` = English |

Contoh proyek lain, hanya modul tertentu, Bahasa Inggris:

```
/asya-user-guideline app=TokoKu app_url=http://localhost:3000 scope=orders,products out=./docs/user-guide format=all lang=en
```

Deteksi stack dilakukan otomatis dari marker proyek (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `*.csproj`, `pubspec.yaml`), jadi tidak terikat pada React.

## Dependency

Skrip `scripts/check-deps.sh` memeriksa semua entri di bawah.

### Wajib

| Dependency | Fungsi | Install jika belum ada |
|---|---|---|
| `markdown-to-pdf` + `node_modules/md-to-pdf` | Export PDF | `npx skills add anthropics/skills@markdown-to-pdf -g -y` lalu `npm install` di direktori skill |
| `pandoc` (3.x) | Export DOCX & fallback PDF | `brew install pandoc` |
| `wkhtmltopdf` atau `weasyprint` | Engine PDF | `brew install wkhtmltopdf` |
| Salah satu: skill `technical-writer` / `article-writing`, atau subagent `document-generator` | Menyusun naskah panduan | `npx skills add <owner>/<repo>@<skill> -g -y` |
| Salah satu skill capture/docs: `browser-qa` / `ui-demo` / `code-tour` | Memetakan flow & screenshot UI | `npx skills add <owner>/<repo>@<skill> -g -y` |

### Opsional

| Dependency | Fungsi |
|---|---|
| `genoffice` | Alternatif export DOCX/PDF bila terinstal (tidak wajib; aplikasinya tidak selalu ada) |
| `graphify` | Mempercepat pemetaan struktur kode lewat knowledge graph (`graphify-out/GRAPH_REPORT.md`) |
| `ui-demo` | Rekam video walkthrough (di luar cakupan panduan Markdown) |

Tool capture (`browse` / `browser` / `playwright` MCP) dicek saat runtime oleh skill, bukan oleh skrip shell.

## Struktur Output

```
<out>/
├── guide-plan.md              # daftar modul + layar yang akan dicapture (tidak diekspor)
├── user-guide.md              # panduan gabungan + Daftar Isi
├── user-guide.docx            # dari pandoc
├── user-guide.pdf             # dari markdown-to-pdf
└── assets/
    └── <slug-modul>/
        └── <slug-layar>.png   # path relatif terhadap <out>
```

## Alur Kerja

1. Parse argumen (`scope`, `app_url`, `out`, `format`).
2. Preflight: jalankan `check-deps.sh`. Jika ada dependency wajib missing, tampilkan perintah install lalu **berhenti**.
3. Discover: baca `docs/`, knowledge graph, dan/atau GitNexus → `guide-plan.md`.
4. Capture: buka `app_url`, screenshot setiap menu/button/jendela ke `assets/<modul>/`.
5. Compile: isi `templates/guide.md` per modul → `user-guide.md` + Daftar Isi.
6. Export: `pandoc --resource-path=<out> <out>/user-guide.md -o <out>/user-guide.docx` → DOCX, `markdown-to-pdf` → PDF (fallback `pandoc --resource-path=<out>` + `wkhtmltopdf`). Flag `--resource-path` wajib agar screenshot relatif tidak hilang saat export dari cwd lain. Verifikasi file ada dan DOCX mengandung `word/media` sebelum klaim selesai.

## Publish ke GitHub

Repo ini dipublikasikan ke `https://github.com/AMETORY/asya-user-guideline-design`. `gh` harus login dulu:

```bash
gh auth login
gh repo create AMETORY/asya-user-guideline-design --public --source=. --remote=origin --push
```
