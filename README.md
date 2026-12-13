# AkademikFC

**AkademikFC** (*Sistem Pakar Rekomendasi Pendampingan Akademik Mahasiswa Menggunakan Metode Forward Chaining*) adalah aplikasi mobile Android berbasis **Flutter**, **Riverpod**, dan **Supabase (PostgreSQL)** yang membantu Dosen Pembimbing Akademik (Dosen PA) dan Admin menentukan jenis pendampingan akademik yang sesuai berdasarkan kondisi akademik mahasiswa secara transparan dan dapat diaudit.

> [!NOTE]
> **AkademikFC** membaca data akademik secara *read-only* dari proyek **Supabase** yang sama dengan **AkademikQ**, tanpa mengubah tabel inti AkademikQ dan berdiri **independen penuh** terhadap **AkademikFT** (tidak menggunakan skor maupun tabel Fuzzy Tsukamoto).

---

## Fitur Utama

1. **Dua Jalur Akses (Layanan Mahasiswa & Portal Dosen PA/Admin)**
   - **Cek Rekomendasi Mahasiswa via NIM (Default, Tanpa Login)**:
     - Halaman awal aplikasi menampilkan pencarian **NIM** dengan tampilan portal layanan akademik yang bebas jargon teknis.
     - Mahasiswa hanya dapat melihat status kelengkapan data, ringkasan kondisi akademik dalam bahasa natural, dan rekomendasi pendampingan milik **NIM-nya sendiri**.
     - Didukung fungsi PostgreSQL `SECURITY DEFINER` (`public.lookup_student_fc_by_nim`) agar aman melewati Row Level Security (RLS) tanpa membuka akses `SELECT` publik ke tabel `respondents`.
   - **Masuk Dosen PA / Admin (Supabase Auth)**:
     - Halaman login beranimasi bertema **Academic Crimson (`#991B1B`) & Warm Amber (`#D97706`)** (tanpa registrasi publik).
     - Membuka **MainShellScreen** dengan navigasi **3 Tab (`NavigationBar`)**: **Monitoring**, **Riwayat**, dan **Pengaturan**.

2. **Dashboard Monitoring PA / Admin (`DashboardView`)**
   - Statistik ringkas: **Total Mahasiswa**, **Siap Analisis**, **Belum Lengkap**, dan **Ditindaklanjuti PA** (dipisahkan tegas antara *status analisis* dan *status konsultasi PA*).
   - Grafik proporsi sebaran rekomendasi (`MentoringDistributionBar`: *Evaluasi / Terpadu*, *Dukungan Terarah*, *Pemeliharaan*).
   - Pencarian **Nama / NIM / Kode Responden**, filter **Program Studi**, filter **Angkatan**, serta `FilterChip` status & kategori rekomendasi.
   - Tombol aksi cepat **"Mulai Konsultasi"** pada kartu mahasiswa yang datanya sudah lengkap.

3. **Validasi Ketat Kelengkapan Data**
   - Sebelum inferensi dijalankan, sistem memvalidasi 3 indikator utama dari AkademikQ:
     1. **IPK (`0.00–4.00`)**: dari `assessment_submissions.gpa` dengan status `SUBMITTED` atau `LOCKED`.
     2. **Kehadiran (`0–100%`)**: dari `v_respondent_research_data.attendance_average` dengan syarat **4/4 semester** berstatus `COMPLETE` (data kosong tidak pernah dianggap `0`).
     3. **Academic Self-Efficacy (`1.00–4.00`)**: dihitung dari `assessment_answers`, `questions` aktif, dan `answer_options.score_value` (menghormati `is_reverse_scored`), dengan seluruh butir aktif wajib terjawab. Skor per **4 dimensi TIASS** dihitung sebagai informasi pendukung bagi Dosen PA.
   - Responden dengan data belum lengkap tetap tampil dengan status **Data Belum Lengkap** beserta daftar kekurangannya.

4. **Mesin Inferensi Forward Chaining (Pure Dart — `lib/domain/expert_system/`)**
   - Terpisah total dari widget Flutter dan query Supabase:
     - **Fact Extraction (`FactExtractor`)**: mengonversi 3 indikator valid menjadi fakta awal (*IPK*: `< 2.75`, `2.75–3.50`, `> 3.50`; *Kehadiran*: `< 75%`, `>= 75%`; *Self-Efficacy Total*: `< 2.50`, `2.50–3.24`, `>= 3.25`).
     - **Data-Driven Forward Chaining (`ForwardChainingEngine`)**: mengevaluasi aturan `IF–THEN` berbasis konjungsi `AND` secara iteratif di *Working Memory*, menjaga *refractoriness* (setiap aturan hanya terpicu sekali untuk mencegah *infinite loop*), mencatat `InferenceIteration` per langkah, dan melakukan *deduplication* rekomendasi menurut tingkat intervensi.
     - **4 Status Hasil Eksplisit (`InferenceStatus`)**: `complete`, `incomplete_data`, `no_matching_rule`, dan `inference_error`.
     - **Selaras Sistem SKS Paket**: seluruh rekomendasi dan pertanyaan konsultasi disesuaikan untuk kurikulum paket (tidak menyarankan pengurangan atau pemilihan SKS di KRS).

5. **Konsultasi Akademik Terpandu 6 Langkah (`GuidedConsultationScreen` — `v2.0-guided`)**
   - Menggunakan **Pendekatan B (Input Sistem Pakar Interaktif)** dengan 5 pertanyaan terstruktur (`Q1–Q5`) yang menambah fakta wawancara ke *Working Memory* bersama fakta AkademikQ (`R01–R16` tetap utuh + aturan tambahan `R17–R21`).
   - Pertanyaan yang belum dijawab atau dilewati (*"Belum dapat dipastikan / Lewati"*) **tidak** menghasilkan fakta negatif.
   - Alur 6 langkah: **Informasi Mahasiswa** $\rightarrow$ **Pertanyaan Terpandu** $\rightarrow$ **Tinjau Fakta** (AkademikQ vs Konsultasi) $\rightarrow$ **Jalankan Inferensi** $\rightarrow$ **Hasil & Rekomendasi** $\rightarrow$ **Simpan Hasil**.

6. **Detail Pendampingan, Riwayat Terpisah, Administrasi KB, & Referensi TIASS**
   - **Detail Pendampingan (`ConsultationDetailScreen`)**: disusun berurutan dari Profil $\rightarrow$ 3 Indikator + *expandable* 4 Dimensi TIASS $\rightarrow$ Kesimpulan Sistem Pakar $\rightarrow$ **Rekomendasi Pendampingan** $\rightarrow$ Tindak Lanjut Konsultasi PA kronologis $\rightarrow$ *expandable* **Jejak Penalaran Teknis (`InferenceTimeline`)** berformat `IF ... AND ... THEN ...`.
   - **Riwayat Terpisah (`HistoryView`)**: memisahkan **Riwayat Analisis Sistem** (`AnalysisHistoryItem`) dan **Catatan Konsultasi PA** (`ConsultationRecord` lengkap dengan tanggal konsultasi, nama PA, ringkasan, kesepakatan tindak lanjut, status, dan jadwal berikutnya), disimpan di `SharedPreferences` lokal serta *best-effort insert* ke Supabase.
   - **Administrasi Knowledge Base (`KnowledgeBaseScreen`)**: menampilkan katalog fakta, ambang konversi, aturan `IF–THEN`, katalog rekomendasi, versi, dan status sumber aktif (**Supabase** vs **Fallback Lokal**).
   - **Pengaturan & Referensi TIASS (`SettingsScreen`, `InstrumentReferenceScreen`)**: profil petugas, mode Terang/Gelap, rujukan literatur, dan daftar butir kuesioner TIASS aktif langsung dari Supabase.

---

## Tech Stack

- **Framework**: Flutter (Dart SDK `^3.13.4`, Material 3)
- **State Management**: `flutter_riverpod` (`^3.5.0`)
- **Backend & Database**: `supabase_flutter` (`^2.18.4`) — Supabase Auth + PostgreSQL + RLS + RPC
- **Local Storage & Formatting**: `shared_preferences` (`^2.5.6`), `intl` (`^0.20.3`)
- **Launcher Icon**: `flutter_launcher_icons` (`^0.14.4`, `assets/icon/app_icon.png`)

---

## Struktur Proyek

```text
.vscode/
└── launch.json                           # Konfigurasi Run/Debug (F5) Chrome dengan .env
assets/
└── icon/
    └── app_icon.png                      # Ikon aplikasi Android
supabase/
├── forward_chaining_schema.sql           # Tabel fc_*, RLS, dan seed fakta & rekomendasi awal
└── rpc_student_fc_nim_lookup.sql         # RPC SECURITY DEFINER pencarian 1 NIM (tanpa login)
lib/
├── main.dart                             # Inisialisasi Supabase, ProviderScope, & _AuthGate
├── core/
│   ├── config/supabase_config.dart       # SUPABASE_URL & SUPABASE_ANON_KEY (--dart-define)
│   ├── constants/app_constants.dart      # Konstanta domain & enum status
│   ├── theme/
│   │   ├── app_theme.dart                # Tema Academic Crimson + Warm Amber (Day/Night)
│   │   └── theme_provider.dart           # NotifierProvider mode tema + SharedPreferences
│   ├── utils/formatters.dart             # Format IPK, %, Self-Efficacy, tanggal, & humanizeCode
│   └── validators/app_validators.dart    # Validator email & kata sandi
├── domain/expert_system/                 # PURE DART (bebas Flutter/Supabase)
│   ├── fc_models.dart                    # Fact, ExpertRule, InferenceIteration, KnowledgeBase, dll.
│   ├── fact_threshold_config.dart        # Ambang batas & FactExtractor
│   ├── consultation_questions.dart       # Katalog 5 pertanyaan terpandu & extractor fakta
│   ├── default_knowledge_base.dart       # KB v1.0 (16 aturan) & v2.0-guided (21 aturan)
│   ├── forward_chaining_engine.dart      # Mesin inferensi Forward Chaining + deduplikasi
│   └── recommendation_presentation.dart  # Helper narasi bahasa Indonesia natural
├── models/
│   ├── user_profile.dart                 # Profil staf (`public.profiles`)
│   ├── respondent_fc_candidate.dart      # Data gabungan responden + status kelayakan & hasil FC
│   ├── analysis_history_item.dart        # Snapshot riwayat analisis sistem
│   └── consultation_record.dart          # Catatan tindak lanjut konsultasi Dosen PA
├── services/
│   ├── supabase_service.dart             # Inisialisasi & provider SupabaseClient
│   └── auth_service.dart                 # Autentikasi Supabase & lookup profil
├── repositories/
│   ├── academic_data_repository.dart     # Fetch data AkademikQ, RPC NIM, skor TIASS, & instrumen
│   ├── knowledge_base_repository.dart    # Load KB dari Supabase + fallback DefaultKnowledgeBase
│   └── analysis_history_repository.dart  # Persistensi lokal (SharedPreferences) + sync insert Supabase
├── shared/widgets/
│   ├── empty_state_view.dart             # Kartu tampilan kosong
│   ├── indicator_metric_card.dart        # Kartu indikator akademik dengan progress & status
│   ├── inference_timeline.dart           # Linimasa penalaran Forward Chaining (IF ... AND ... THEN ...)
│   ├── mentoring_distribution_bar.dart   # Segmented bar sebaran rekomendasi
│   ├── recommendation_card.dart          # Kartu rekomendasi terstruktur (PA & Mahasiswa)
│   ├── status_badge.dart                 # Badge status semantik
│   └── student_profile_header.dart       # Header identitas mahasiswa
└── features/
    ├── student_lookup/                   # Layar default cek rekomendasi mahasiswa via NIM
    ├── auth/                             # LoginScreen beranimasi (Dosen PA / Admin) & controller
    ├── shell/                            # MainShellScreen (NavigationBar 3 tab)
    ├── dashboard/                        # DashboardView monitoring PA, distribusi, & filter
    ├── consultation_detail/              # Detail pendampingan 6 seksi & jejak inferensi
    ├── guided_consultation/              # GuidedConsultationScreen wizard 6 langkah
    ├── history/                          # HistoryView (Riwayat Analisis & Catatan Konsultasi PA)
    ├── knowledge_base/                   # KnowledgeBaseScreen (Fakta, Aturan IF–THEN, Rekomendasi)
    └── settings/                         # SettingsScreen & InstrumentReferenceScreen (TIASS)
test/
├── domain/expert_system/
│   ├── forward_chaining_engine_test.dart # Unit test ekstraksi fakta, chaining, siklik, & edge cases
│   ├── guided_consultation_test.dart     # Unit test Konsultasi Terpandu (Approach B) & v2.0-guided
│   └── recommendation_presentation_test.dart # Unit test narasi natural & ConsultationRecord
├── repositories/
│   └── self_efficacy_test.dart           # Unit test skor TIASS, reverse scoring, & dimensi
└── widget_test.dart                      # Widget smoke test konfigurasi Supabase
```

---

## Setup Database Supabase

AkademikFC menggunakan database Supabase bersama milik **AkademikQ** (`respondents`, `study_programs`, `concentrations`, `instruments`, `questions`, `answer_options`, `assessment_submissions`, `assessment_answers`, `attendance_records`, `attendance_semester_status`, `profiles`, dan view `v_respondent_research_data`).

Untuk menyiapkan tabel khusus Forward Chaining dan akses NIM mahasiswa:
1. Buka **Supabase Dashboard → SQL Editor** pada proyek Supabase Anda.
2. Jalankan [supabase/forward_chaining_schema.sql](file:///c:/Users/DD/Documents/Projects/AplikasiMobile/akademikfc/supabase/forward_chaining_schema.sql).
3. Jalankan [supabase/rpc_student_fc_nim_lookup.sql](file:///c:/Users/DD/Documents/Projects/AplikasiMobile/akademikfc/supabase/rpc_student_fc_nim_lookup.sql).

---

## Konfigurasi, Menjalankan, & Build

### 1. Setup `.env`
Salin `.env.example` menjadi `.env` di root proyek, lalu isi dengan kredensial proyek Supabase Anda (**jangan** gunakan `service_role` key):
```env
SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

### 2. Menjalankan Aplikasi (Debug)
- Di VS Code, cukup tekan **F5** (menggunakan [.vscode/launch.json](file:///c:/Users/DD/Documents/Projects/AplikasiMobile/akademikfc/.vscode/launch.json) untuk target Chrome dengan `--dart-define-from-file=.env`).
- Atau melalui terminal:
```bash
flutter pub get
flutter run --dart-define-from-file=.env
```

### 3. Pengujian & Analisis Kode
```bash
flutter analyze
flutter test
```

### 4. Build APK Release Android
```bash
flutter build apk --release --dart-define-from-file=.env
```
Hasil build berada di `build/app/outputs/flutter-apk/app-release.apk`.
