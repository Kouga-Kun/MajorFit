# MajorFit — Platform Bimbingan Pendidikan & Perencanaan Karier SMA/SMK

**MajorFit** adalah platform web fungsional untuk membantu siswa SMA/SMK kelas 10–12 mengenali minat melalui **Tes Minat RIASEC**, mengukur kesiapan akademik melalui **Tes Kemampuan Akademik**, menghasilkan **Rekomendasi Jurusan (Indeks Kecocokan MajorFit)** berbasis kombinasi kedua tes, mengeksplorasi jurusan/profesi/universitas/beasiswa, serta menyusun **Career Planner**.

Aplikasi ini mengimplementasikan **pemisahan penuh antara Student Portal dan Admin Enterprise Console** — berbeda dari sisi layout, sidebar, navigasi, konten, route guard Flutter Web, dan proteksi middleware role Laravel API — dengan tetap memakai **satu identitas visual MajorFit**, **satu sistem autentikasi Laravel Sanctum**, dan **satu database MySQL**.

---

## 1. Arsitektur & Struktur Project

Lokasi project: `C:\Users\ACER\.gemini\antigravity\scratch\majorfit`

```text
majorfit/
├── backend/                     # Laravel 13 REST API + Sanctum + MySQL
│   ├── app/
│   │   ├── Http/
│   │   │   ├── Controllers/Api/V1/
│   │   │   │   ├── AuthController.php
│   │   │   │   ├── StudentDashboardController.php
│   │   │   │   ├── ProfileController.php
│   │   │   │   ├── AssessmentController.php
│   │   │   │   ├── RecommendationController.php
│   │   │   │   ├── CatalogController.php
│   │   │   │   ├── FavoriteController.php
│   │   │   │   ├── CareerPlannerController.php
│   │   │   │   └── Admin/       # 10 Admin Enterprise Controllers
│   │   │   ├── Middleware/      # EnsureRole, EnsureActiveUser
│   │   │   └── Requests/Auth/   # Form Request Validation
│   │   ├── Models/              # 22 Eloquent Models & Relasi
│   │   ├── Policies/            # AssessmentAttemptPolicy, CareerPlanPolicy
│   │   └── Services/            # RiasecScoringService, AcademicScoringService,
│   │                            # RecommendationService, AnalyticsService, AuditLogService
│   ├── database/
│   │   ├── migrations/          # Skema relasional MySQL + FK + index + unique + soft deletes
│   │   └── seeders/             # UserSeeder, AssessmentSeeder, CatalogSeeder, SampleStudentJourneySeeder
│   ├── routes/api.php           # Prefix /api/v1/ (Public Auth, Student RBAC, Admin RBAC)
│   └── tests/                   # PHPUnit Feature & Unit Tests
└── frontend/                    # Flutter Web (Riverpod + GoRouter + Dio + fl_chart)
    ├── lib/
    │   ├── app/
    │   │   ├── theme/           # MajorFit Design System (Navy, Modern Blue, Plus Jakarta Sans)
    │   │   ├── network/         # ApiClient (Dio + Sanctum Bearer Interceptor)
    │   │   └── router/          # GoRouter dengan Auth & Role Route Guards
    │   ├── core/                # Models, AuthNotifier, Shared Widgets
    │   └── features/
    │       ├── auth/            # Login terpadu, Register, Forgot/Reset Password, 403 Forbidden
    │       ├── student/         # StudentShell (11 menu) + 11 halaman fitur siswa
    │       └── admin/           # AdminShell Enterprise (6 grup, 14 menu) + 14 halaman admin
    └── test/widget_test.dart    # Pengujian widget layout, responsivitas, dan route guard
```

---

## 2. Konfigurasi Database MySQL & `.env`

### A. Menyiapkan Database MySQL (Laragon / MySQL 8.4)
1. Jalankan layanan **MySQL** (misalnya melalui Laragon → klik **Start All**).
2. Buat database `majorfit`:
   ```sql
   CREATE DATABASE IF NOT EXISTS majorfit CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```

### B. Konfigurasi `backend/.env`
Salin `backend/.env.example` ke `backend/.env` jika belum tersedia, lalu sesuaikan koneksi MySQL:

```env
APP_NAME=MajorFit
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000
FRONTEND_URL=http://localhost:5500

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=majorfit
DB_USERNAME=root
DB_PASSWORD=

SANCTUM_STATEFUL_DOMAINS=localhost,localhost:5500,127.0.0.1,127.0.0.1:8000
CORS_ALLOWED_ORIGINS=http://localhost:5500,http://127.0.0.1:5500
```

> **Catatan Keamanan:** Jangan pernah menyimpan kredensial atau `APP_KEY` production di repositori publik.

---

## 3. Cara Menjalankan Backend Laravel

```powershell
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\backend

# 1. Jalankan migration dan seeder data awal MajorFit
php artisan migrate:fresh --seed

# 2. Pastikan symlink storage aktif (untuk upload foto profil)
php artisan storage:link

# 3. Jalankan server REST API Laravel
php artisan serve --host=127.0.0.1 --port=8000
```

API aktif di `http://127.0.0.1:8000/api/v1`.

---

## 4. Cara Menjalankan Frontend Flutter Web

```powershell
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\frontend

# 1. Pastikan dependency terpasang
C:\flutter\bin\flutter.bat pub get

# 2. Jalankan Flutter Web pada Chrome (terhubung ke Laravel API lokal)
C:\flutter\bin\flutter.bat run -d chrome --web-port=5500 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Untuk build produksi web:
```powershell
C:\flutter\bin\flutter.bat build web --release --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

---

## 5. Akun Pengujian (Seeder Pengembangan Lokal)

Akun berikut dibuat oleh `UserSeeder` & `SampleStudentJourneySeeder` untuk pengujian lokal:

| Role | Email | Kata Sandi Lokal | Kondisi Data Awal |
|---|---|---|---|
| **Admin** | `admin@majorfit.id` | `AdminMajorFit123!` | Akses penuh Console Admin Enterprise |
| **Student (Lengkap)** | `budi.santoso@student.majorfit.id` | `StudentMajorFit123!` | Sudah menyelesaikan RIASEC + Akademik, memiliki rekomendasi v1, favorit, dan Career Plan |
| **Student (Baru/Kosong)** | `siti.rahma@student.majorfit.id` | `StudentMajorFit123!` | Belum mengikuti tes (ideal untuk menguji empty state & pengerjaan tes dari awal) |
| **Student (Kelas 10)** | `dimas.pratama@student.majorfit.id` | `StudentMajorFit123!` | Akun siswa kelas 10 IPS untuk pengujian filter manajemen siswa |

---

## 6. Alur Autentikasi, RBAC, dan Pemisahan Dashboard

1. **Satu Sistem Login:** Seluruh pengguna masuk melalui `/login` (`POST /api/v1/auth/login`).
2. **Verifikasi Role Server-Side:** Backend Laravel memeriksa kolom `role` dan `status` di database (tidak pernah mempercayai `role` dari payload registrasi/frontend) lalu menerbitkan token **Laravel Sanctum**.
3. **Redirect Otomatis:**
   - `student` → `/student/dashboard` (`StudentShell`: sidebar putih ramah siswa, 11 menu, header sapaan & notifikasi).
   - `admin` → `/admin/dashboard` (`AdminShell`: sidebar enterprise Deep Navy dengan 6 grup / 14 menu, header breadcrumb, dan tombol Logout).
4. **Proteksi Berlapis:**
   - **Frontend Route Guard (`GoRouter`):** Pengguna belum login diarahkan ke `/login`. Student yang mengakses `/admin/*` diarahkan ke halaman `403 — Akses Ditolak` (`/forbidden`). Admin yang mengakses `/student/*` diarahkan ke `/forbidden`.
   - **Backend Middleware (`auth:sanctum`, `active`, `role:student`, `role:admin`) & Policies:** Request tanpa login → `HTTP 401`; role tidak berhak atau mengakses data siswa lain → `HTTP 403`.
   - **Keamanan Tes Akademik:** Field `is_correct` dan `score_value` disembunyikan pada model `AssessmentOption` sehingga kunci jawaban tidak pernah dikirim ke frontend siswa; seluruh penilaian dilakukan di backend (`AcademicScoringService` & `RiasecScoringService`).

---

## 7. Daftar Endpoint REST API (`/api/v1`)

### Autentikasi & Profil
- `POST /auth/register` — Registrasi akun siswa baru
- `POST /auth/login` — Login tunggal Student & Admin
- `POST /auth/logout` — Revoke token Sanctum
- `GET /auth/me` — Data pengguna terautentikasi
- `POST /auth/forgot-password`, `POST /auth/reset-password` — Pemulihan kata sandi
- `GET /profile`, `PUT /profile`, `POST /profile/avatar`, `PUT /profile/password`

### Student Portal (`middleware: role:student`)
- `GET /student/dashboard` — Ringkasan dashboard personal siswa
- `GET /assessments`, `GET /assessments/{id}`, `GET /assessments/{id}/questions`
- `POST /assessments/{id}/attempts`, `GET /attempts/{id}`, `PUT /attempts/{id}/answers`, `POST /attempts/{id}/submit`, `GET /attempts/{id}/result`
- `GET /assessment-history`, `GET /assessment-history/{id}`
- `POST /recommendations/generate`, `GET /recommendations/latest`, `GET /recommendations/history`, `GET /recommendations/history/{id}`
- `GET /majors`, `GET /majors/{id}`, `GET /careers`, `GET /careers/{id}`
- `GET /universities`, `GET /universities/{id}`, `GET /universities/{id}/programs`
- `GET /scholarships`, `GET /scholarships/{id}`
- `GET /favorites`, CRUD `/favorites/majors`, `/favorites/careers`, `/favorites/scholarships`
- CRUD `/career-plans`, `/career-plans/{plan}/tasks`, `/career-plan-tasks/{task}`

### Admin Console (`prefix: /admin`, `middleware: role:admin`)
- `GET /admin/dashboard`, `GET /admin/analytics`, `GET /admin/audit-logs`
- `GET /admin/students`, `GET /admin/students/{id}`, `PATCH /admin/students/{id}/status`
- `GET/POST/PUT /admin/assessments`, `POST /admin/assessments/{id}/archive`, `POST /admin/assessments/{id}/new-version`, `POST /admin/assessments/{id}/domains`, `PUT /admin/domains/{id}`
- `GET/POST/PUT/DELETE /admin/questions`
- `GET/POST/PUT/DELETE /admin/majors`, `PUT /admin/majors/{id}/profiles`
- `GET/POST/PUT/DELETE /admin/careers`
- `GET/POST/PUT/DELETE /admin/universities`, `POST /admin/universities/{id}/programs`, `PUT/DELETE /admin/study-programs/{id}`
- `GET/POST/PUT/DELETE /admin/scholarships`
- `GET/PUT /admin/recommendation-config`, `GET /admin/major-profiles`
- `GET/PUT /admin/settings`, `POST /admin/admins`, `PATCH /admin/admins/{id}/status`

---

## 8. Algoritma Rekomendasi & Versioning

- **Interest Fit (0–100):** Dihitung menggunakan **Cosine Similarity** antara vektor 6 dimensi RIASEC siswa (`R, I, A, S, E, C`) dan profil RIASEC target setiap jurusan.
- **Academic Fit (0–100):** Dihitung menggunakan **Weighted Target Proficiency Attainment** pada 4 dimensi akademik (`NUM, VER, LOG, SPA`).
- **Indeks Kecocokan MajorFit (Compatibility Index):**
  $$\text{Final Score} = \left(\frac{W_{\text{interest}}}{100} \times \text{Interest Fit}\right) + \left(\frac{W_{\text{academic}}}{100} \times \text{Academic Fit}\right)$$
  dengan bobot awal **70% Minat** dan **30% Akademik** yang dapat dikonfigurasi admin (validasi total tepat 100%).
- **Snapshot Immutability:** Setiap pembaruan bobot membuat versi baru di `recommendation_configs` dan dicatat ke `admin_audit_logs` tanpa mengubah hasil rekomendasi historis pada `recommendation_runs` dan `recommendation_items`.

---

## 9. Menjalankan Pengujian Otomatis

### Backend Laravel (Unit & Feature Tests)
```powershell
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\backend
php artisan test
```

### Frontend Flutter Web (Static Analysis & Widget Tests)
```powershell
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\frontend
C:\flutter\bin\flutter.bat analyze
C:\flutter\bin\flutter.bat test
```
