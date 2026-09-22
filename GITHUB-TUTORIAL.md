# Tutorial GitHub — 2 Akun + Push Repo Ini

Panduan lengkap: pakai **2 akun git** dalam satu laptop (Bitbucket kantor + GitHub personal),
lalu push folder `devops-showcase` ini ke GitHub personal-mu. Semua perintah dijalankan di
**Git Bash** (bukan CMD/PowerShell).

> Setup-mu sekarang: git global = akun kantor (email kantormu), 1 SSH key
> `~/.ssh/id_ed25519` untuk Bitbucket. Tutorial ini nambah akun GitHub personal **tanpa
> mengganggu** yang kantor.

---

## Daftar isi
1. [Prasyarat](#0-prasyarat)
2. [Setup SSH 2 akun](#1-setup-ssh-2-akun)
3. [Buat repo kosong di GitHub](#2-buat-repo-kosong-di-github)
4. [Push folder ini pertama kali](#3-push-folder-ini-pertama-kali)
5. [Workflow harian](#4-workflow-harian)
6. [Verifikasi identitas commit](#5-verifikasi-identitas-commit)
7. [Troubleshooting](#6-troubleshooting)
8. [Opsional: auto-switch identitas per folder](#7-opsional-auto-switch-identitas-per-folder)

---

## 0. Prasyarat

- Git sudah terinstal (`git --version`).
- Punya akun GitHub personal (daftar di github.com kalau belum).
- Tahu **username** dan **email** GitHub personal-mu.

---

## 1. Setup SSH 2 akun

**1a. Bikin SSH key BARU khusus GitHub personal** (key kantor `id_ed25519` dibiarkan):

```bash
ssh-keygen -t ed25519 -C "github-personal" -f ~/.ssh/id_ed25519_personal
```

Tekan Enter saja saat ditanya passphrase (atau isi kalau mau lebih aman). Hasil: 2 file baru —
`id_ed25519_personal` (private, RAHASIA) dan `id_ed25519_personal.pub` (public).

**1b. Salin PUBLIC key:**

```bash
cat ~/.ssh/id_ed25519_personal.pub
```

Copy seluruh barisnya (mulai `ssh-ed25519 ...`).

**1c. Tempel ke GitHub:** buka github.com → **Settings** → **SSH and GPG keys** →
**New SSH key** → Title: `laptop-kerja` → tempel → **Add SSH key**.

**1d. Buat file `~/.ssh/config`** (kalau belum ada). Jalankan:

```bash
cat >> ~/.ssh/config <<'EOF'

# GitHub personal
Host github-personal
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519_personal
    IdentitiesOnly yes
EOF
```

> `github-personal` itu **alias**. Nanti saat clone/remote, pakai `github-personal` sebagai
> ganti `github.com` supaya SSH otomatis pilih key personal.

**1e. Tes koneksi:**

```bash
ssh -T git@github-personal
```

Harus muncul: `Hi <username-personal>! You've successfully authenticated...`
Kalau muncul nama itu, berarti benar.

---

## 2. Buat repo kosong di GitHub

1. github.com → tombol **New** (atau github.com/new).
2. Repository name: **`devops-showcase`**.
3. Visibility: **Public** (biar bisa dilihat recruiter).
4. **JANGAN** centang "Add a README / .gitignore / license" — folder ini sudah punya.
5. **Create repository**.

Catat username-mu; URL repo jadi: `github.com/<username>/devops-showcase`.

---

## 3. Push folder ini pertama kali

Buka Git Bash, masuk ke folder ini:

```bash
cd /c/personal/devops-showcase
```

**3a. Inisialisasi git:**

```bash
git init -b main
```

**3b. Set identitas KHUSUS repo ini** (biar commit pakai email personal, bukan email kantor):

```bash
git config user.name "Dede Romansyah"
git config user.email "EMAIL_PERSONAL@gmail.com"     # ← ganti email GitHub personal-mu
```

> Ini override lokal. Git global tetap email kantor untuk repo di `C:\DSS`.

**3c. Tambah remote pakai ALIAS** `github-personal` (bukan github.com):

```bash
git remote add origin git@github-personal:USERNAME/devops-showcase.git   # ← ganti USERNAME
```

**3d. Commit & push:**

```bash
git add .
git commit -m "docs: DevOps delivery platform portfolio"
git push -u origin main
```

Selesai. Refresh halaman repo di GitHub — semua file muncul, README tampil otomatis.

---

## 4. Workflow harian

Tiap kali ada perubahan:

```bash
cd /c/personal/devops-showcase
git status                 # lihat apa yang berubah
git add .                  # stage semua (atau: git add <file>)
git commit -m "pesan singkat yang jelas"
git push                   # kirim ke GitHub
```

Tarik perubahan dari GitHub (kalau edit dari web/laptop lain):

```bash
git pull
```

---

## 5. Verifikasi identitas commit

Pastikan commit ke repo personal **tidak** ke-author pakai email kantor:

```bash
git config user.email                 # harus email personal
git log -1 --format='%an <%ae>'       # cek author commit terakhir
```

Kalau `git log` masih nunjukin email kantor, ulangi langkah **3b**, lalu perbaiki commit terakhir:

```bash
git commit --amend --reset-author --no-edit
git push --force-with-lease
```

---

## 6. Troubleshooting

**`git@github.com: Permission denied (publickey).`**
Kamu clone/remote pakai `github.com`, bukan alias. Perbaiki:
```bash
git remote set-url origin git@github-personal:USERNAME/devops-showcase.git
```

**Salah akun / mau cek key mana yang dipakai:**
```bash
ssh -T git@github-personal          # harus username personal
ssh -vT git@github-personal 2>&1 | grep -i "offering\|identity"   # lihat key yang dikirim
```

**Push minta password (bukan SSH):** berarti remote masih HTTPS. Ganti ke SSH-alias (perintah di atas).

**Bitbucket kantor jadi bermasalah?** Tidak akan — Bitbucket tetap pakai `id_ed25519` / HTTPS
seperti sebelumnya. Repo di `C:\DSS` tak tersentuh.

---

## 7. Opsional: auto-switch identitas per folder

Biar tak perlu set `user.email` tiap repo personal. Edit `~/.gitconfig`, tambah di paling bawah:

```ini
[includeIf "gitdir:C:/personal/"]
    path = C:/personal/.gitconfig-personal
```

Lalu buat `C:/personal/.gitconfig-personal`:

```bash
cat > /c/personal/.gitconfig-personal <<'EOF'
[user]
    name = Dede Romansyah
    email = EMAIL_PERSONAL@gmail.com
EOF
```

Hasil: semua repo di `C:\personal\` otomatis pakai email personal; repo di `C:\DSS\` tetap
email kantor. Langkah 3b jadi tak perlu lagi untuk repo personal berikutnya.

---

## ⚠️ Sebelum push — cek keamanan

Repo ini sudah tersanitasi (tak ada secret). Tapi biasakan cek sebelum tiap push publik:

```bash
git grep -nEi "password|secret|api.?key|BEGIN .*PRIVATE KEY|192\.168\." || echo "bersih"
```

Kalau ada yang muncul selain placeholder, **jangan push** — ganti dulu jadi placeholder.
`.gitignore` di repo ini sudah blokir `*.tfstate`, `*.env`, dan file key.
