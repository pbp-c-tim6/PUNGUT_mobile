# Panduan Pengembangan PUNGUT Mobile

Panduan singkat untuk anggota tim: di mana menaruh kode, cara menjalankan aplikasi, dan cara memanggil API Django.

## Pembagian folder

Tiap anggota bekerja di foldernya sendiri supaya tidak bentrok saat merge.

| Modul | PIC | Flutter | Django API |
| --- | --- | --- | --- |
| 1. Auth & Profile | Faaiz | `lib/modules/accounts/` | `apps/accounts/api_urls.py` → `/api/accounts/` |
| 2. Event & Report | Michelle | `lib/modules/events/` | `apps/events/api_urls.py` → `/api/events/` |
| 3. Maps | Adinda | `lib/modules/maps/` | `apps/maps/api_urls.py` → `/api/maps/` |
| 4. Activity & Feed | Kevin | `lib/modules/activity/` | `apps/activity/api_urls.py` → `/api/activity/` |
| 5. Gamifikasi & Admin | Sabri | `lib/modules/gamification/` | `apps/gamification/api_urls.py` → `/api/gamification/` |

File bersama (ubah hanya setelah bilang ke grup):

- `lib/core/` berisi config, API client, session login, dan tema.
- `lib/shell/main_shell.dart` berisi navigasi bawah (satu tab per modul).
- `lib/main.dart`
- Di Django: `config/settings.py`, `config/urls.py`, `config/api_urls.py`, `core/api.py`.

Halaman awal tiap modul masih memakai `ModulePlaceholder`. Ganti isinya dengan halaman modulmu.

## Menjalankan aplikasi

```bash
flutter pub get

# Ke server PWS (default)
flutter run

# Ke Django lokal (jalankan dulu: python manage.py runserver)
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000      # emulator Android
```

Setelah `git pull` di repo Django, jalankan `pip install -r requirements.txt` dan `python manage.py migrate` (ada tabel token baru).

## Login

- Login: `POST /api/auth/token/` dengan body `{"username", "password"}`, balikan `{"token", "user"}`.
- Data user yang sedang login: `GET /api/auth/me/`.
- Logout: `POST /api/auth/logout/`.

Di Flutter cukup pakai `Session`:

```dart
final session = context.watch<Session>();
if (session.isLoggedIn) { ... session.user!.username ... session.isAdmin ... }
```

Token otomatis dikirim di setiap request lewat `ApiClient`.

## Memanggil API dari Flutter

```dart
final api = context.read<Session>().api;

final list = await api.get('/api/events/') as List;           // GET
final created = await api.post('/api/events/', body: {...});  // POST JSON
await api.patch('/api/events/3/', body: {...});
await api.delete('/api/events/3/');
await api.multipart('/api/activity/', fields: {...}, files: [   // upload foto
  http.MultipartFile.fromBytes('photo', bytes, filename: 'foto.jpg'),
]);
```

Kalau gagal, semua method melempar `ApiException`. Isinya `message` (siap ditampilkan) dan `fieldError('nama_field')` untuk error validasi form. URL gambar dari server bisa dilengkapi dengan `AppConfig.absoluteUrl(path)`.

## Membuat endpoint DRF (di repo Django)

Taruh serializer di `serializers.py`, view atau viewset di `api_views.py`, lalu daftarkan di `api_urls.py` modulmu:

```python
# apps/events/api_urls.py
from rest_framework.routers import SimpleRouter
from .api_views import EventViewSet, ReportViewSet

router = SimpleRouter()
router.register("reports", ReportViewSet, basename="report")  # /api/events/reports/
router.register("", EventViewSet, basename="event")            # /api/events/
urlpatterns = router.urls
```

Pakai `SimpleRouter`, bukan `DefaultRouter`, kalau ada prefix kosong `""`. Halaman root bawaan `DefaultRouter` akan menutupi endpoint list. Taruh juga prefix kosong paling akhir.

Default izin akses: tamu boleh `GET`, aksi lain wajib login. Kalau butuh aturan lain, ubah `permission_classes` di view-mu. Endpoint bisa dicoba langsung di browser (misalnya `http://localhost:8000/api/events/`) memakai tampilan bawaan DRF.
