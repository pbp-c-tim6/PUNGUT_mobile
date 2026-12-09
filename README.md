# PUNGUT Mobile

> **Aplikasi mobile komunitas untuk menemukan, mengorganisir, dan mencatat kegiatan clean-up lingkungan.**
> Versi Flutter dari situs web PUNGUT (Proyek Tengah Semester), dibuat untuk Proyek Akhir Semester PBP Gasal 2026/2027.

| | |
| --- | --- |
| Situs web (PWS) | https://muhammad-sabri51-pungut.pws.cs.ui.ac.id |
| Repositori web (Django) | https://github.com/pbp-c-tim6/PUNGUT- |
| Desain Figma | [Desain PUNGUT di Figma](https://www.figma.com/design/3KRhqR1P4zh8yblqcFtfuv/Pungut?node-id=0-1&t=OXg5jleUHtNtvnci-1) |
| Tautan APK | [Unduh APK terbaru (GitHub Releases)](https://github.com/pbp-c-tim6/PUNGUT_mobile/releases/latest) |
| Video promosi (bonus) | [Video promosi PUNGUT di Instagram](https://www.instagram.com/reel/DgvAEk6B55g/) |

---

## 1. Anggota Kelompok

| No | Nama | NPM |
| --- | --- | --- |
| 1 | Faaiz Abdallah Dhewanto | 2506610286 |
| 2 | Michelle Yuyun Margarethy Aritonang | 2506656961 |
| 3 | Adinda Madya Aliyah | 2506656362 |
| 4 | Kevin Ryan Ezekiel | 2506621466 |
| 5 | Muhammad Sabri | 2506623793 |

---

## 2. Deskripsi Aplikasi

**PUNGUT** adalah platform komunitas yang membantu pengguna menemukan, melaporkan, dan mengorganisir kegiatan *clean-up* lingkungan. Pengguna dapat membuat *event*, mengajak orang lain bergabung, melaporkan lokasi kotor, mencatat aktivitas dan kontribusi, serta melihat perkembangan lewat poin, lencana, *leaderboard*, dan *streak*.

**PUNGUT Mobile** membawa fitur tersebut ke perangkat bergerak. Aplikasi ini **tidak menyimpan data sendiri**: semua data tetap berada di situs web Django yang sudah dibuat di Proyek Tengah Semester, lalu diambil dan dikirim lewat *web service* Django REST Framework. Data yang diubah di situs web akan langsung terlihat di aplikasi, dan sebaliknya.

> *"PUNGUT mengubah kegiatan clean-up dari aktivitas sekali-sekali menjadi aktivitas komunitas yang dapat ditemukan, diikuti, dicatat, dan dilakukan secara konsisten."*

Tampilan aplikasi memakai warna dan huruf judul yang sama dengan situs web (hijau tua, latar putih kehijauan, judul serif) supaya identitas visualnya selaras.

---

## 3. Daftar Modul dan Pembagian Kerja

Setiap anggota mengerjakan **satu modul**: endpoint DRF di proyek Django, serta halaman Flutter yang terhubung ke endpoint tersebut.

| No | Modul | PIC | Halaman Flutter | Endpoint Django |
| --- | --- | --- | --- | --- |
| 1 | Authentication & User Profile | Faaiz Abdallah Dhewanto | `lib/modules/accounts/` | `/api/auth/`, `/api/accounts/` |
| 2 | Event Management & Location Report | Michelle Yuyun Margarethy Aritonang | `lib/modules/events/` | `/api/events/` |
| 3 | Maps & Interactive Location | Adinda Madya Aliyah | `lib/modules/maps/` | `/api/maps/` |
| 4 | Activity Tracking & Community Feed | Kevin Ryan Ezekiel | `lib/modules/activity/` | `/api/activity/` |
| 5 | Gamifikasi, Analytics & System Administration | Muhammad Sabri | `lib/modules/gamification/` | `/api/gamification/` |

### Cakupan per modul

1. **Authentication & User Profile (Faaiz)**: login, registrasi, logout, dan profil pengguna.
2. **Event Management & Location Report (Michelle)**: daftar dan detail *event* clean-up, serta laporan lokasi kotor.
3. **Maps & Interactive Location (Adinda)**: titik laporan dan *event* aktif di peta, dengan filter status dan kategori sampah.
4. **Activity Tracking & Community Feed (Kevin)**: *feed* aktivitas publik, pencatatan aktivitas, *like*, dan komentar.
5. **Gamifikasi, Analytics & System Administration (Sabri)**: *leaderboard*, lencana, *streak*, notifikasi, Dashboard Saya, serta dashboard admin (moderasi laporan dan kelola user).

### Status endpoint API

Semua endpoint berada di bawah `/api/` pada proyek Django dan **sudah berjalan di PWS**. Pembaruan terakhir: 9 Desember 2026.

| Modul | Endpoint | Metode | Akses |
| --- | --- | --- | --- |
| Bersama | `/api/` | GET | Publik |
| Bersama | `/api/auth/token/` (login, balikan token) | POST | Publik |
| Bersama | `/api/auth/logout/`, `/api/auth/me/` | POST, GET | Login |
| 1 | `/api/accounts/register/` | POST | Publik |
| 1 | `/api/accounts/profile/`, `/profile/<id>/` | GET, PATCH | Publik / pemilik profil |
| 1 | `/api/accounts/profile/<id>/followers/`, `/following/`, `/follow/` | GET, POST | Publik / Login |
| 1 | `/api/accounts/settings/`, `/settings/password/` | GET, PATCH, POST | Login |
| 2 | `/api/events/`, `/api/events/<id>/` | GET, POST, PATCH, DELETE | Publik / pembuat *event* |
| 2 | `/api/events/mine/`, `/<id>/join/`, `/<id>/cancel-join/`, `/<id>/<aksi>/` | GET, POST | Login |
| 2 | `/api/events/<id>/comments/`, `/comments/<id>/like/` | GET, POST | Publik / Login |
| 2 | `/api/events/reports/`, `/reports/<id>/`, `/reports/stats/` | GET, POST, PATCH, DELETE | Publik / pelapor |
| 2 | `/api/events/users/<id>/` | GET | Publik |
| 3 | `/api/maps/locations/` | GET, POST | Publik |
| 4 | `/api/activity/`, `/api/activity/<id>/` | GET, DELETE | Publik / pemilik |
| 4 | `/api/activity/create/` | POST | Login |
| 4 | `/api/activity/<id>/like/`, `/<id>/comments/`, `/comments/<id>/like/` | GET, POST | Publik / Login |
| 4 | `/api/activity/users/<id>/` | GET | Publik |
| 5 | `/api/gamification/leaderboard/?period=month\|all\|neighborhood` | GET | Publik |
| 5 | `/api/gamification/badges/`, `/me/` (Dashboard Saya) | GET | Login |
| 5 | `/api/gamification/users/<id>/badges/` | GET | Publik |
| 5 | `/api/gamification/notifications/`, `/<id>/read/`, `/read-all/` | GET, POST | Login |
| 5 | `/api/gamification/admin/summary/`, `/admin/moderation/`, `/admin/moderation/<id>/<keputusan>/` | GET, POST | Admin |
| 5 | `/api/gamification/admin/users/`, `/admin/users/<id>/toggle-active/` | GET, POST | Admin |

> Tabel ini diperbarui oleh masing-masing PIC setiap ada endpoint baru yang di-*merge*.

### Halaman yang sudah tersedia

| Halaman | Modul | Keterangan |
| --- | --- | --- |
| Masuk, Daftar, Profil, Edit Profil, Pengaturan | 1 | Login, registrasi, profil dengan *follow*, tab aktivitas dan *event* pengguna, unggah foto profil, ubah password |
| Event, Detail Event, Form Event, Laporan Lokasi | 2 | Jelajahi dan cari *event*, buat dan kelola *event*, bergabung, komentar, serta laporan lokasi kotor dengan pemilih lokasi |
| Peta | 3 | Peta interaktif titik laporan dan *event*, filter kategori, pencarian lokasi, pilihan *layer*, dan tambah lokasi |
| Aktivitas | 4 | *Feed* aktivitas (Home dan Likes), detail, buat aktivitas dengan foto, *like*, komentar, dan balasan |
| Peringkat, Lencana, Dashboard Saya | 5 | *Leaderboard* per periode (bulan ini, semua, lingkungan) dengan podium, daftar lencana, serta ringkasan poin dan *streak* pribadi |
| Notifikasi | 5 | Daftar notifikasi dengan filter, tandai dibaca satu per satu atau sekaligus |
| Dashboard Admin, Moderasi Laporan, Kelola User | 5 | Ringkasan platform, verifikasi laporan, serta blokir dan aktifkan kembali akun (khusus admin) |

Navigasi utama memakai **bottom navigation bar** dengan lima tab: Aktivitas, Event, Peta, Peringkat, dan Profil. Ikon lonceng untuk Notifikasi muncul di *app bar* setelah pengguna login.

---

## 4. Peran Pengguna (Aktor)

| Peran | Hak akses |
| --- | --- |
| **Guest** (belum login) | Melihat daftar dan detail *event*, aktivitas publik, peta, dan *leaderboard*. |
| **User / Volunteer** (sudah login) | Semua akses Guest, ditambah: bergabung atau membatalkan keikutsertaan *event*, membuat *event* dan laporan lokasi, mencatat aktivitas, *like* dan komentar, menerima notifikasi, serta memperoleh poin dan lencana. Pembuat *event* otomatis menjadi penyelenggara, jadi tidak ada peran khusus *organizer*. |
| **Admin** | Mengelola pengguna (*ban* dan *unban*), moderasi laporan dan konten, serta melihat dashboard ringkasan platform. |

Aplikasi mengenali peran dari data user yang dikirim server saat login (`is_admin`). Jika pengguna adalah admin, tombol **Dashboard Admin** muncul di tab Peringkat. Dari sana admin bisa memoderasi laporan serta memblokir dan mengaktifkan kembali akun. Server tetap memeriksa hak admin di setiap endpoint admin.

---

## 5. Alur Integrasi Data Aplikasi Mobile dengan Situs Web (PWS)

Aplikasi mobile dan situs web memakai **satu sumber data yang sama**, yaitu basis data pada proyek Django yang di-*deploy* di PWS. Aplikasi Flutter tidak memiliki data statis.

```
┌──────────────────┐   HTTPS + JSON    ┌─────────────────────────┐        ┌────────────────┐
│  Aplikasi Flutter │ ───────────────▶ │  Django REST Framework   │ ─────▶ │  Basis data     │
│  (PUNGUT Mobile)  │ ◀─────────────── │  /api/...  (PWS)         │ ◀───── │  (sama dgn web) │
└──────────────────┘                   └─────────────────────────┘        └────────────────┘
                                                    ▲
                                       Situs web PUNGUT (template Django)
```

### Langkah demi langkah

1. **Login.** Pengguna mengisi username dan password di aplikasi. Aplikasi mengirim `POST /api/auth/token/`. Django memeriksa akunnya (akun yang di-*ban* ditolak), lalu membalas dengan **token** dan data singkat user. Token disimpan di perangkat (`shared_preferences`) sehingga pengguna tidak perlu login ulang.
2. **Memanggil endpoint.** Setiap *request* berikutnya otomatis membawa header `Authorization: Token <token>`. Pembungkus HTTP ini ada di `lib/core/api_client.dart`, jadi semua modul memakainya tanpa menulis ulang.
3. **Django memproses.** Setiap endpoint (*view* DRF) membaca data dari model yang sama dengan situs web, memakai fungsi yang sama untuk perhitungan (misalnya *leaderboard*), lalu *serializer* mengubahnya menjadi **JSON**.
4. **Flutter mengolah JSON.** Respons di-*decode* lalu diubah menjadi objek Dart lewat `fromJson` (contoh: `lib/modules/gamification/models.dart`).
5. **Tampil di layar.** Halaman memanggil `setState`, lalu widget digambar ulang dengan data terbaru. Saat memuat, aplikasi menampilkan indikator loading. Saat gagal (server mati, token kedaluwarsa, tidak ada koneksi), aplikasi menampilkan pesan yang jelas dan tombol **Coba lagi**.
6. **Mengirim data.** Aksi seperti menandai notifikasi dibaca, *like*, atau komentar dikirim dengan `POST` ke endpoint yang sesuai. Perubahan langsung tersimpan di basis data yang sama, sehingga **langsung terlihat di situs web**, dan sebaliknya.
7. **Logout.** Aplikasi mengirim `POST /api/auth/logout/`, token dihapus dari server dan dari perangkat.

### Contoh: halaman Peringkat

```
Flutter  LeaderboardPage
   │  GET /api/gamification/leaderboard/?period=month
   ▼
Django   api_views.leaderboard()
   │  hitung dengan verified_waste_leaders()  (fungsi yang sama dengan halaman web)
   │  LeaderboardRowSerializer → JSON
   ▼
Flutter  Leaderboard.fromJson() → setState() → daftar peringkat tampil
```

### Keamanan

- Login memakai token, dan akun yang di-*ban* tidak bisa masuk.
- Endpoint notifikasi wajib login, dan pengguna hanya bisa mengakses notifikasinya sendiri.
- Endpoint admin hanya bisa diakses akun staf (`IsAdminUser`). Admin tidak bisa memblokir dirinya sendiri, superuser, atau sesama staf.
- Aturan akses endpoint modul lain mengikuti implementasi masing-masing PIC.
- CORS hanya aktif untuk path `/api/`.

---

## 6. Teknologi

| Bagian | Teknologi |
| --- | --- |
| Aplikasi mobile | Flutter (Dart), Material 3 |
| Manajemen state | `provider` |
| Pemanggilan API | `http` |
| Penyimpanan token | `shared_preferences` |
| *Web service* | Django REST Framework, `TokenAuthentication`, `django-cors-headers` |
| Basis data | Sama dengan situs web (SQLite saat lokal, PostgreSQL di PWS) |

### Struktur folder

```
lib/
├── main.dart                  Titik awal aplikasi
├── core/                      Dipakai semua modul
│   ├── config.dart            Alamat server
│   ├── api_client.dart        Pembungkus HTTP + penanganan error
│   ├── session.dart           Status login dan token
│   └── theme.dart             Warna dan font (selaras dengan situs web)
├── shell/main_shell.dart      Navigasi bawah (satu tab per modul)
├── widgets/                   Widget bersama
└── modules/
    ├── accounts/              Modul 1
    ├── events/                Modul 2
    ├── maps/                  Modul 3
    ├── activity/              Modul 4
    └── gamification/          Modul 5
```

Panduan menambahkan halaman dan memanggil API ada di [PANDUAN_DEV.md](PANDUAN_DEV.md).

---

## 7. Menjalankan Aplikasi

Aplikasi memerlukan server Django yang berjalan. Secara bawaan, aplikasi terhubung ke PWS. Untuk mengujinya ke server lokal:

**Terminal 1: server Django** (repositori [PUNGUT-](https://github.com/pbp-c-tim6/PUNGUT-))

```bash
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver
```

**Terminal 2: aplikasi Flutter**

```bash
flutter pub get

# Ke server lokal, lewat Chrome
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000

# Ke server lokal, lewat emulator Android
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Ke PWS (bawaan)
flutter run
```

### Menjalankan test

```bash
flutter analyze
flutter test
```

### Membuat APK

```bash
flutter build apk --release
```

APK dirilis sebagai **Release** di repositori GitHub ini dan di **Bitrise**.

---

## 8. Penggunaan AI

Tim menggunakan alat bantu AI sebagai *coding assistant*. Detail penggunaan, batasan, dan peninjauan ditulis oleh masing-masing PIC untuk modulnya.

### Modul 5: Gamifikasi, Analytics & System Administration (Muhammad Sabri)

**Alat yang digunakan:** Claude Code (Anthropic) di VS Code.

**Jenis bantuan:** menyusun kerangka aplikasi Flutter bersama (navigasi, klien API, sesi login, tema), termasuk halaman awal tiap modul serta file `api_urls.py` kosong di tiap app Django. AI juga menulis endpoint DRF dan halaman Flutter modul 5 (Peringkat, Lencana, Dashboard Saya, Notifikasi, Dashboard Admin, Moderasi Laporan, Kelola User), *unit test* Django dan Flutter, menyamakan teks dan tampilan aplikasi dengan situs web, mengaudit keamanan kedua repo sebelum pengumpulan, serta membantu menelusuri *error*.

**Batasan yang ditetapkan developer:** AI boleh mengubah file tetapi tidak boleh melakukan *commit* atau *push*. *Commit*, *push*, dan *pull request* modul 5 dilakukan oleh developer pada *branch* terpisah. Setelah kerangka bersama selesai, AI hanya mengubah file modul 5 dan file bersama yang diminta developer.

**Keterbatasan AI dan perbaikan manual:** AI sempat salah menandai endpoint Activity sebagai berjalan karena hanya melihat hasil `manage.py check`. Kesalahan ini ditemukan saat audit dengan data uji, lalu statusnya dikoreksi. Masalah di modul lain dilaporkan ke anggota terkait.

### Modul 1–4

> _Diisi oleh masing-masing PIC: alat AI yang digunakan, jenis bantuan, contoh prompt, dan penegasan bahwa keputusan diambil oleh developer._

---

## Lampiran

Bagian berikut dipertahankan dari README sebelumnya.

<details>
<summary>Penggunaan AI pada Proyek Tengah Semester (situs web)</summary>

## 11. Penggunaan AI

Selama proses pengembangan PUNGUT, tim menggunakan alat bantu AI (seperti GitHub Copilot dan ChatGPT) sebagai *coding assistant* untuk mempercepat penulisan kode, membantu analisis kode, dan mengeksplorasi alternatif implementasi. Penggunaan AI bersifat **membantu**, bukan menggantikan keputusan pengembangan. Seluruh keputusan mengenai fitur yang diimplementasikan, standar kualitas, arsitektur, serta detail perubahan pada setiap fitur tetap diambil oleh developer yang bersangkutan.

Berikut adalah rincian penggunaan AI per modul:

### a. Modul Authentication & User Profile (Faaiz Abdallah Dhewanto)

GitHub Copilot digunakan untuk membantu penulisan *codebase* pada modul ini. *Prompt* yang digunakan mencakup instruksi spesifik terkait implementasi fitur (seperti implementasi *modal*, interaktivitas *tab profile*, dan lain-lain), serta analisis kode untuk membantu pemahaman developer terhadap alur yang sedang dikerjakan. Keputusan mengenai fitur apa yang diimplementasikan, apakah suatu fitur sudah memenuhi standar, serta detail perubahan pada fitur tertentu dilakukan sepenuhnya oleh developer.

### b. Modul Event Management & Location Report (Michelle Yuyun Margarethy Aritonang)

> _[Isi dengan alat AI yang digunakan (mis. GitHub Copilot / ChatGPT), jenis bantuan (mis. scaffolding CRUD, validasi form, dsb.), contoh prompt, dan penegasan bahwa keputusan desain & kualitas fitur diambil oleh developer.]_

### c. Modul Maps & Interactive Location (Adinda Madya Aliyah)

> _[Isi dengan alat AI yang digunakan (mis. GitHub Copilot / ChatGPT), jenis bantuan (mis. integrasi Overpass API, render marker peta, filter/search, dsb.), contoh prompt, dan penegasan bahwa keputusan desain & kualitas fitur diambil oleh developer.]_

### d. Modul Activity Tracking & Community Feed (Kevin Ryan Ezekiel)

**Alat yang digunakan:** Gemini (Antigravity Agent) sebagai *coding assistant* interactive dengan fitur membaca codebase, membantu refactoring, dan pemeriksaan pengujian lokal.

**Jenis bantuan:**
- Implementasi fitur CRUD aktivitas, upload & validasi foto, filter & sort pada feed, interaksi sosial (like, komentar, reply), serta aturan pada penghapusan aktivitas.
- Penyusunan rangkaian unit test models/forms/views/AJAX serta functional test Selenium.
- Perbaikan styling UI (tata letak grid, centering empty state, badge).

**Strategi prompt:** instruksi disampaikan berbasis kebutuhan penjelasan & pendekatan kebutuhan fitur dan aturan bisnis yang jelas, dilanjutkan dengan review dan verifikasi bertahap.
Contoh prompt:
- *"Tolong analisa hubungan hapus aktivitas dengan point gain dan leaderboard, apakah point otomatis hilang jika aktivitas dihapus, apa pendekatan terbaiknya?"*
- *"Apa pendekatan yang tepat agar pada tab activity, sebuah activity berstatus pending hanya dapat dilihat oleh creator, sementara tetap hidden dari user lain dan tetap dapat diverifikasi oleh host event?"*
- *"Tolong periksa diff dan pastikan tidak ada styling modul lain yang rusak"* dilakukan sebelum melakukan push secara manual

**Batasan yang ditetapkan developer:** AI bertindak murni sebagai asisten, bukan pengambil keputusan. Kendali penuh terhadap logika bisnis, arsitektur data, dan tinjauan kode berada sepenuhnya di tangan developer. Selain itu, seluruh tindakan git commit, push, pull request, maupun merge pull request pada main dilakukan secara sadar dan manual oleh developer. AI juga dibatasi untuk fokus memodifikasi modul Activity dan template/style terkait tanpa merusak fungsionalitas modul anggota kelompok lain.

**Keterbatasan AI dan perbaikan manual:**
- Developer menetapkan pembatasan ketat di mana aktivitas yang sudah terverifikasi tidak boleh dihapus demi menjaga integritas poin dan leaderboard.
- AI menghasilkan beberapa ketidaksesuaian visual (ukuran avatar yang tertimpa class global, alignment status kosong) yang kemudian diperiksa dan disempurnakan manual.
- Developer mengoreksi struktur test suite awal AI menjadi terpisah per domain (test_models, test_forms, test_views_extended, test_ajax, test_browser) agar lebih modular dan terarah.
- AI sempat membuat data uji dengan status verifikasi pending tanpa menyertakan objek Event, sehingga melanggar aturan database (CHECK constraint). Masalah ini diidentifikasi dan diperbaiki dengan melengkapi relasi event pada setiap skenario tes.

### e. Modul Gamifikasi, Analytics & System Administration (Muhammad Sabri)

**Alat yang digunakan:** hanya **Claude Code** (Anthropic) di VS Code, sebagai *coding assistant* yang bisa membaca repo, menjalankan perintah (`check`, test, `git status`), dan menulis kode.

**Jenis bantuan:**
- Implementasi fitur modul 5: leaderboard & badges, *streak* mingguan, notifikasi (*signals*), Dashboard Saya, dashboard admin (moderasi laporan, moderasi konten, ban/unban), ajakan ke event, Django Form, dan AJAX.
- Penulisan *unit test* dan *functional test* (Selenium), serta pengukuran *coverage*.
- *Debugging*: error setelah *merge*/*pull*, konflik *migration*, dan error saat *deploy* ke PWS.
- Pengecekan sebelum *push*: simulasi *merge* dengan `main` dan menjalankan test di salinan repo terpisah.

**Strategi prompt:** kebutuhan disampaikan dalam bahasa sehari-hari beserta aturannya, lalu hasil dicek dan dikoreksi secara bertahap. Contoh prompt:
- *"Streak mingguan, baru dianggap aktif setelah 3 minggu berturut-turut, gambarnya dimulai dari biji lalu tunas, pohon muda, pohon dewasa."*
- *"Badges ini ga usah ada namanya, buat 1 doang yang isinya lock sama unlock."*
- *"Tambahkan AJAX dan Django form"* setelah membandingkan rubrik penilaian dengan kondisi modul.
- *"Cek dulu sebelum gw push"* untuk memastikan perubahan aman digabung dengan pekerjaan anggota lain.

**Batasan yang ditetapkan developer:** 
- Awalnya AI hanya boleh membaca dan memberi saran; kode diberikan sebagai teks dan disalin manual. Setelah itu AI boleh mengubah file, tetapi **tidak boleh melakukan commit atau push**. Seluruh commit, push, dan Pull Request dilakukan oleh developer.
- AI hanya mengubah file modul 5. Perubahan pada file anggota lain dilakukan hanya dengan izin pemiliknya; selebihnya bug dilaporkan ke anggota terkait.

**Keterbatasan AI dan perbaikan manual:**
- AI sempat langsung mengubah file saat masih diminta hanya memberi saran; developer meminta perubahan itu dibatalkan dan aturan kerja diperjelas.
- Beberapa usulan AI ditolak atau diubah oleh developer: fitur *level* dibatalkan, tab "Dashboard Saya" dipindah ke menu profil, filter tab Badges dihapus, dan menu Event/Laporan di sidebar admin dihapus.
- Aturan perhitungan berat sampah ditentukan developer: kg dihitung dari laporan yang diverifikasi admin **dan** aktivitas event yang diverifikasi penyelenggara.
- AI tidak bisa melihat dashboard/log PWS; developer menyalin log error sehingga penyebabnya (library `psycopg2` dan variabel database yang belum diisi) bisa ditemukan.
- Beberapa test pertama yang ditulis AI salah asumsi (misalnya jumlah badge yang diperoleh dan format HTML profil yang diubah anggota lain), lalu diperbaiki setelah test dijalankan.

Keputusan fitur, aturan bisnis, tampilan akhir, dan kapan perubahan digabungkan tetap diambil oleh developer. Seluruh kode yang dihasilkan dijalankan, diuji, dan ditinjau sebelum di-*merge*.

### Catatan Umum

- AI digunakan sebagai **alat bantu penulisan dan eksplorasi**, bukan sebagai pengambil keputusan.
- Semua kode yang dihasilkan AI ditinjau, diuji, dan disesuaikan oleh developer sebelum di-*merge*.
- Keputusan terkait arsitektur, pemilihan *library*, standar kualitas, serta cakupan fitur sepenuhnya berada di tangan tim developer.

</details>

<details>
<summary>Rencana integrasi awal oleh Faaiz (ditulis sebelum DRF diterapkan)</summary>

## 10. Rencana Integrasi Flutter ↔ Django

> Dokumen perencanaan untuk repo Flutter. Menjelaskan **bagaimana** aplikasi mobile akan dibuat kompatibel dengan backend Django.
>
> ⚠️ **Status:** DRF belum diterapkan dan kontrak API belum final. Rencana ini bertahap.

---

### 1. Kondisi Saat Ini

| Aspek | Status |
|-------|--------|
| Backend | Django (web app), belum pakai DRF |
| Autentikasi | Django default (session-based) |
| Database | Supabase (Postgres) |
| Kontrak API | Belum ditetapkan |
| Aplikasi Flutter | Flutter 3.47.9, klien `http` |

**Implikasi:** belum ada API JSON resmi, jadi aplikasi Flutter belum bisa terhubung ke backend nyata sampai DRF dan kontrak API tersedia.

---

### 2. Prinsip

1. **API-first** — semua data untuk Flutter lewat endpoint JSON, bukan scraping HTML.
2. **Kontrak dulu** — format request/response disepakati sebelum kode ditulis.
3. **Versioning sejak awal** — base path `/api/v1/`.
4. **Paralel** — Flutter dikembangkan dengan mock sambil menunggu backend.

---

### 3. Kebutuhan Klien per Modul

Dipakai agar tidak ada kebutuhan mobile yang terlewat saat DRF dirancang.

| Modul | Kebutuhan Flutter |
|---|---|
| Auth & Profile | Register, login, logout, refresh, CRUD profil, upload foto |
| Event & Location Report | CRUD event, join/leave, CRUD laporan, upload foto, koordinat |
| Maps | Daftar titik + filter status/kategori |
| Activity & Feed | CRUD aktivitas, feed, follow, like, komentar |
| Gamifikasi & Notif | Poin, badge, leaderboard, streak, notifikasi |

---

### 4. Tahapan

#### Fase 0 — Kesepakatan Bersama *(sebelum DRF ditulis)*
- [ ] Base path `/api/v1/`
- [ ] Format error standar
- [ ] Format tanggal (ISO 8601, UTC)
- [ ] Format pagination
- [ ] Strategi autentikasi mobile
- [ ] Kepemilikan panggilan Overpass API

#### Fase 1 — Fondasi API 
- [ ] Pasang DRF + versioning
- [ ] Format error seragam
- [ ] CORS
- [ ] Autentikasi sesuai Fase 0
- [ ] Pagination & filtering global

#### Fase 2 — Fondasi Klien Flutter *(paralel, pakai mock)*
- [ ] Injeksi `API_BASE_URL` via `--dart-define`
- [ ] HTTP client wrapper (header, timeout, retry)
- [ ] Pemetaan error backend → error Flutter
- [ ] Model + `fromJson`/`toJson`
- [ ] Repository layer per modul
- [ ] Mock repository untuk pengembangan UI
- [ ] Secure storage untuk kredensial

#### Fase 3 — Autentikasi End-to-End
- [ ] Endpoint login/logout/refresh siap
- [ ] Simpan kredensial aman
- [ ] Refresh otomatis + penanganan 401 global

#### Fase 4 — Implementasi Modul
Per modul selesai jika: terhubung API nyata, menangani loading/empty/error, menangani 401/403/404/500.

#### Fase 5 — QA
- [ ] Uji ke deployment PWS
- [ ] Upload file
- [ ] Peta & filter
- [ ] Notifikasi
- [ ] Kondisi jaringan buruk

#### Fase 6 — Rilis
- [ ] Kebijakan versi API minimum
- [ ] Prosedur penanganan perubahan breaking

---

### 5. Keputusan Terbuka

| # | Pertanyaan | Dampak ke Flutter |
|---|---|---|
| 1 | Autentikasi mobile: DRF Token / JWT / Session? | Menentukan alur refresh & penyimpanan kredensial |
| 2 | Overpass dipanggil dari Flutter atau lewat Django? | Menentukan cache & rate limit |
| 3 | Notifikasi: push (FCM) atau polling? | Menentukan dependensi platform |
| 4 | Upload foto: multipart atau presigned URL? | Menentukan alur upload |
| 5 | Flutter juga target web? | Menentukan CORS & penyimpanan kredensial |
| 6 | Modul Admin masuk mobile? | Menentukan jumlah layar |
| 7 | Pagination: page atau cursor? | Mempengaruhi state feed/leaderboard |

---

### 6. Risiko

| Risiko | Mitigasi |
|---|---|
| Flutter terblokir backend belum siap | Fase 3 dengan mock |
| Autentikasi terlambat diputuskan | Prasyarat Fase 1 |
| Versi lama klien rusak | Perubahan API aditif |

---

### 7. Status

| Fase | Status |
|---|---|
| 0 — Kesepakatan | ⬜ |
| 1 — Fondasi API | ⬜ |
| 2 — Kontrak per modul | ⬜ |
| 3 — Fondasi klien | ⬜ |
| 4 — Autentikasi E2E | ⬜ |
| 5 — Implementasi modul | ⬜ |
| 6 — QA | ⬜ |
| 7 — Rilis | ⬜ |

</details>
