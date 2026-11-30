# asya-user-guideline

Skill OpenCode untuk membuat panduan pengguna aplikasi web apa pun secara otomatis: membaca dokumentasi dan alur fitur, mengambil tangkapan layar menu/button/jendela, menyusunnya jadi satu dokumen Markdown, lalu mengekspor ke DOCX dan PDF. Nama skill adalah branding; dapat dipakai untuk proyek lain.

## Cara Install

Ada dua cara. Pilih salah satu.

### Opsi A — HTTP catalog (direkomendasikan)

Tambahkan basis URL katalog ke `~/.config/opencode/opencode.jsonc` (atau `opencode.jsonc` proyek). OpenCode mengunduh skill beserta `scripts/` dan `templates/` otomatis, dan meng-refresh cache saat `version` di `index.json` naik.

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "skills": [
    "https://raw.githubusercontent.com/AMETORY/asya-user-guideline-design/main/"
  ]
}
```

Jalankan `/reload` setelah mengubah config. Tidak perlu restart.

Setiap kali file di `asya-user-guideline/` berubah, naikkan `version` di `index.json` agar OpenCode me-refresh cache.

### Opsi B — Copy / symlink lokal

Source skill ada di direktori `asya-user-guideline/` di repo ini (bukan di root).

```bash
# OpenCode
mkdir -p ~/.config/opencode/skills/asya-user-guideline
cp -R asya-user-guideline/. ~/.config/opencode/skills/asya-user-guideline/

# Alias lintas runtime (Claude Code / Codex / Gemini)
mkdir -p ~/.agents/skills
ln -s ~/.config/opencode/skills/asya-user-guideline ~/.agents/skills/asya-user-guideline
```

Atau tautkan langsung dari clone repo (mudah di-update):

```bash
ln -s <path-repo-ini>/asya-user-guideline ~/.config/opencode/skills/asya-user-guideline
```

Verifikasi:

```bash
bash asya-user-guideline/scripts/check-deps.sh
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
| `name` | slug `<app>-<scope>` | Prefix unik semua file hasil. Hindari tabrakan antar request; berikan nilai berbeda untuk request dengan app+scope sama |

Contoh proyek lain, hanya modul tertentu, Bahasa Inggris:

```
/asya-user-guideline app=TokoKu app_url=http://localhost:3000 scope=orders,products name=tokoku-orders out=./docs/user-guide format=all lang=en
```

Contoh request lain pada app+scope yang sama:

```
/asya-user-guideline app=ASYA scope=karyawan name=asya-karyawan-onboarding out=./docs/user-guide format=all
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
├── <name>-guide-plan.md          # daftar modul + layar (tidak diekspor)
├── <name>-user-guide.md          # panduan gabungan + Daftar Isi
├── <name>-user-guide.docx        # dari pandoc
├── <name>-user-guide.pdf         # dari markdown-to-pdf
└── assets/
    └── <name>/
        └── <slug-modul>/
            └── <slug-layar>.png  # path relatif terhadap <out>
```

## Alur Kerja

1. Parse argumen (`app`, `app_url`, `scope`, `out`, `format`, `lang`, `name`).
2. Preflight: jalankan `check-deps.sh`. Jika ada dependency wajib missing, tampilkan perintah install lalu **berhenti**.
3. Discover: baca `docs/`, knowledge graph, dan/atau GitNexus → `<name>-guide-plan.md`.
4. Capture: buka `app_url`, screenshot setiap menu/button/jendela ke `assets/<name>/<modul>/`.
5. Compile: isi `templates/guide.md` per modul → `<name>-user-guide.md` + Daftar Isi.
6. Export: `pandoc --resource-path=<out> <out>/<name>-user-guide.md -o <out>/<name>-user-guide.docx` → DOCX, `markdown-to-pdf` → PDF (fallback `pandoc --resource-path=<out>` + `wkhtmltopdf`). Flag `--resource-path` wajib agar screenshot relatif tidak hilang saat export dari cwd lain. Verifikasi file ada dan DOCX mengandung `word/media` sebelum klaim selesai.

## Publish ke GitHub

Repo ini dipublikasikan ke `https://github.com/AMETORY/asya-user-guideline-design`. `gh` harus login dulu:

```bash
gh auth login
gh repo create AMETORY/asya-user-guideline-design --public --source=. --remote=origin --push
```
