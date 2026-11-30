---
name: asya-user-guideline
description: Buat panduan pengguna aplikasi web apa pun dari dokumentasi dan alur fitur, ambil screenshot menu/button/jendela, susun jadi satu Markdown, lalu ekspor ke DOCX dan PDF. Pakai saat diminta panduan pengguna, user guide, dokumentasi aplikasi, atau capture UI. Nama skill ini adalah branding; dapat dipakai untuk proyek apa pun.
---

# asya-user-guideline

Orkestrator untuk menghasilkan panduan pengguna. Ikuti enam langkah ini berurutan. Jangan menginstal dependency apa pun secara otomatis.

Gaya respons mengikuti aturan proyek target bila ada (mis. `AGENTS.md`): jawaban/aksi pertama di baris pertama, tanpa pembuka basa-basi; kerja >1 langkah memakai daftar bernomor maksimal 5 item; tiap giliran sebut status.

## Langkah 1. Parse argumen

Terima argumen: `app`, `app_url`, `scope`, `out`, `format`, `lang`, `name`. Default: `app=ASYA` (branding), `app_url=http://localhost:5189`, `scope=all`, `out=<target>/docs/user-guide`, `format=all`, `lang=id`.

- `name=` adalah label unik per request dan dipakai sebagai prefix semua file hasil. Bila tidak diberikan, turunkan dari `<app>-<scope>` yang sudah di-slug (huruf kecil + dash): `app=ASYA scope=karyawan` → `name=asya-karyawan`; `scope=all` → `asya-all`. Jika dua request memiliki app+scope sama tetapi tujuan berbeda, berikan `name` berbeda, mis. `asya-karyawan-onboarding`. Jangan pernah menimpa file request lain.
- `app` = nama aplikasi yang dipakai sebagai judul panduan. Boleh diganti untuk proyek lain.
- `app_url` = URL aplikasi yang akan dicapture. Default `http://localhost:5189` hanya berlaku bila `app=ASYA`. Jika `app` bukan ASYA dan `app_url` tidak diberikan, tanya satu pertanyaan singkat untuk URL aplikasi sebelum lanjut.
- `scope=all` berarti seluruh modul; jika tidak, pisahkan dengan koma, mis. `payroll,crm`.
- Ubah tiap nama modul jadi slug huruf kecil + dash.
- `format` salah satu: `md`, `docx`, `pdf`, `all`.
- `lang=id|en` menentukan bahasa panduan. `id` = Bahasa Indonesia, `en` = English.

Sebut ringkas argumen yang dipakai sebelum lanjut. Nama skill tetap `asya-user-guideline` untuk branding apa pun proyeknya.

## Langkah 2. Preflight dependency

Jalankan `bash scripts/check-deps.sh` dari direktori skill ini (lokasi alternatif: `<skill-dir>/scripts/check-deps.sh`).

- Jika exit `1`: tampilkan baris `MISSING` beserta perintah installnya, lalu **berhenti**. Jangan lanjut ke langkah 3 dan jangan menjalankan perintah install itu sendiri.
- Jika exit `0`: lanjut.

Cek juga tool capture secara runtime: harus tersedia salah satu `browse`, `browser`, atau `playwright`. Jika tidak ada, berhenti dengan pesan yang menyebut ketiga nama itu.

## Langkah 3. Discover — petakan modul dan layar

Deteksi dulu stack proyek dari marker yang ada di root: `package.json` (JS/TS), `pyproject.toml` atau `requirements.txt` (Python), `go.mod` (Go), `Cargo.toml` (Rust), `*.csproj` (.NET), `pubspec.yaml` (Flutter). Jangan asumsikan React.

Baca sumber yang tersedia (pakai yang ada, lewati yang tidak ada):

- `docs/` di proyek target (desain, spec, changelog).
- `graphify-out/GRAPH_REPORT.md` bila ada.
- GitNexus (`query` / `context` / `impact`) bila terindeks.
- `AGENTS.md` / `CLAUDE.md` bila ada, untuk konvensi dan struktur lokal.
- Fallback sesuai stack: telusuri direktori source dan definisi route untuk memetakan modul → halaman → komponen.

Tulis `<out>/<name>-guide-plan.md`: daftar modul yang masuk `scope`, layar per modul, dan URL relatif untuk tiap layar. File ini tidak ikut diekspor.

## Langkah 4. Capture — screenshot tiap layar

Untuk tiap layar di `<name>-guide-plan.md`:

1. Buka `app_url` + route layar memakai tool capture yang tersedia (`browse` / `browser` / `playwright`).
2. Screenshot menu, button, atau jendela yang relevan.
3. Simpan ke `<out>/assets/<name>/<slug-modul>/<slug-layar>.png` (path relatif terhadap `<out>`).
4. Catat caption singkat dan urutan klik di `<name>-guide-plan.md`.

Jangan menghasilkan panduan tanpa screenshot nyata. Jika sebuah layar tidak bisa dibuka, catat sebagai CATATAN di modul itu dan lanjut.

## Langkah 5. Compile — susun Markdown

Untuk tiap modul, salin `templates/guide.md` dan isi placeholder:

- `{{MODULE}}` — nama modul.
- `{{TUJUAN}}` — fungsi modul, 1–2 kalimat.
- `{{PRASYARAT}}` — akses/permission yang dibutuhkan.
- `{{LANGKAH}}` — daftar bernomor, satu aksi per langkah.
- `{{SCREENSHOT}}` — `![caption](assets/<name>/<slug-modul>/<slug-layar>.png)`.
- `{{CATATAN}}` — gotcha atau batasan.

Gabungkan semua modul jadi `<out>/<name>-user-guide.md` dengan Daftar Isi di atas. Judul dokumen memakai nilai `app`. Semua teks mengikuti `lang`: `id` → Bahasa Indonesia, `en` → English (termasuk judul bagian pada template).

## Langkah 6. Export — DOCX dan PDF

Sesuai `format`:

- `md`: cukup `<out>/<name>-user-guide.md`.
- `docx`: `pandoc --resource-path=<out> <out>/<name>-user-guide.md -o <out>/<name>-user-guide.docx`. Flag `--resource-path` WAJIB agar path gambar relatif (`assets/...`) di-resolve terhadap direktori output, bukan cwd saat ini. Tanpa flag ini screenshot hilang dari DOCX tanpa error.
- `pdf`: pakai skill `markdown-to-pdf` — jalankan `node <path-skill>/scripts/convert.cjs --input <out>/<name>-user-guide.md --output <out>/<name>-user-guide.pdf`. Path skill ditemukan saat runtime (mis. `~/.agents/skills/markdown-to-pdf`). Jika gagal, fallback `pandoc --resource-path=<out> <out>/<name>-user-guide.md -o <out>/<name>-user-guide.pdf` dengan engine `wkhtmltopdf`.
- `all`: lakukan ketiganya.

`genoffice` boleh dipakai sebagai alternatif bila terinstal, tetapi bukan dependency wajib.

Verifikasi: setiap file yang diminta harus ada di disk dan ukurannya bukan nol. Klaim selesai hanya setelah verifikasi ini lolos.
