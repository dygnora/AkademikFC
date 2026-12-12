-- ============================================================================
-- AkademikFC: Knowledge Base, Riwayat Analisis, & Catatan Konsultasi
-- Metode: Forward Chaining (Sistem Pakar Rekomendasi Pendampingan Akademik)
-- Jalankan di Supabase Dashboard -> SQL Editor
-- ============================================================================
-- CATATAN PENTING:
-- 1. Skrip ini TIDAK mengubah tabel inti milik AkademikQ.
-- 2. Seluruh aturan & fakta awal berstatus DRAFT / SIMULATION ONLY sampai
--    divalidasi oleh Dosen PA / Pakar Domain.
-- 3. Memisahkan `fc_analysis_history` (hasil inferensi otomatis + kb_version)
--    dengan `fc_consultation_records` (catatan tindak lanjut nyata Dosen PA).
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.fc_facts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  fact_code text NOT NULL UNIQUE,
  fact_name text NOT NULL,
  description text NOT NULL,
  fact_type text NOT NULL CHECK (fact_type IN ('INITIAL', 'DERIVED', 'GOAL')),
  source_variable text,
  evidence_note text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.fc_rules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_code text NOT NULL UNIQUE,
  rule_name text NOT NULL,
  description text NOT NULL,
  priority_order integer NOT NULL DEFAULT 100,
  validation_status text NOT NULL DEFAULT 'DRAFT'
    CHECK (validation_status IN ('DRAFT', 'VALIDATED', 'ARCHIVED')),
  kb_version text NOT NULL DEFAULT 'v1.0-sim',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.fc_rule_conditions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_id uuid NOT NULL REFERENCES public.fc_rules(id) ON DELETE CASCADE,
  fact_id uuid NOT NULL REFERENCES public.fc_facts(id) ON DELETE RESTRICT,
  condition_order integer NOT NULL DEFAULT 1,
  UNIQUE (rule_id, fact_id)
);

CREATE TABLE IF NOT EXISTS public.fc_rule_conclusions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_id uuid NOT NULL REFERENCES public.fc_rules(id) ON DELETE CASCADE,
  fact_id uuid NOT NULL REFERENCES public.fc_facts(id) ON DELETE RESTRICT,
  UNIQUE (rule_id, fact_id)
);

CREATE TABLE IF NOT EXISTS public.fc_recommendations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recommendation_code text NOT NULL UNIQUE,
  title text NOT NULL,
  category text NOT NULL,
  description text NOT NULL,
  action_steps jsonb NOT NULL DEFAULT '[]'::jsonb,
  trigger_fact_id uuid REFERENCES public.fc_facts(id) ON DELETE SET NULL,
  priority_order integer NOT NULL DEFAULT 100,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.fc_analysis_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  respondent_id uuid NOT NULL REFERENCES public.respondents(id) ON DELETE CASCADE,
  analyzed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  result_status text NOT NULL CHECK (
    result_status IN ('complete', 'incomplete_data', 'no_matching_rule', 'inference_error')
  ),
  input_snapshot jsonb NOT NULL DEFAULT '{}'::jsonb,
  initial_facts jsonb NOT NULL DEFAULT '[]'::jsonb,
  derived_facts jsonb NOT NULL DEFAULT '[]'::jsonb,
  fired_rules jsonb NOT NULL DEFAULT '[]'::jsonb,
  recommendations_output jsonb NOT NULL DEFAULT '[]'::jsonb,
  kb_version text NOT NULL DEFAULT 'v1.0-sim',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.fc_consultation_records (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  analysis_id uuid REFERENCES public.fc_analysis_history(id) ON DELETE SET NULL,
  respondent_id uuid NOT NULL REFERENCES public.respondents(id) ON DELETE CASCADE,
  advisor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  consultation_date timestamptz NOT NULL DEFAULT now(),
  notes text NOT NULL,
  follow_up_status text NOT NULL DEFAULT 'SCHEDULED'
    CHECK (follow_up_status IN ('SCHEDULED', 'IN_PROGRESS', 'COMPLETED')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- Row Level Security (RLS)
-- ============================================================================
ALTER TABLE public.fc_facts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fc_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fc_rule_conditions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fc_rule_conclusions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fc_recommendations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fc_analysis_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fc_consultation_records ENABLE ROW LEVEL SECURITY;

-- Helper expression: authenticated user exists in public.profiles
DO $$
BEGIN
  -- Read policies for authenticated staff
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_facts_staff_read') THEN
    CREATE POLICY fc_facts_staff_read ON public.fc_facts
      FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_rules_staff_read') THEN
    CREATE POLICY fc_rules_staff_read ON public.fc_rules
      FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_rule_conditions_staff_read') THEN
    CREATE POLICY fc_rule_conditions_staff_read ON public.fc_rule_conditions
      FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_rule_conclusions_staff_read') THEN
    CREATE POLICY fc_rule_conclusions_staff_read ON public.fc_rule_conclusions
      FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_recommendations_staff_read') THEN
    CREATE POLICY fc_recommendations_staff_read ON public.fc_recommendations
      FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_analysis_history_staff_read') THEN
    CREATE POLICY fc_analysis_history_staff_read ON public.fc_analysis_history
      FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_analysis_history_staff_insert') THEN
    CREATE POLICY fc_analysis_history_staff_insert ON public.fc_analysis_history
      FOR INSERT TO authenticated
      WITH CHECK (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'fc_consultation_records_staff_all') THEN
    CREATE POLICY fc_consultation_records_staff_all ON public.fc_consultation_records
      FOR ALL TO authenticated
      USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()))
      WITH CHECK (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid()));
  END IF;
END $$;

-- ============================================================================
-- Seed Knowledge Base Simulasi v1.0-sim (DRAFT / SIMULATION ONLY)
-- ============================================================================
INSERT INTO public.fc_facts (fact_code, fact_name, description, fact_type, source_variable, evidence_note)
VALUES
  ('IPK_PERLU_PERHATIAN', 'IPK Perlu Perhatian (< 2.75)', 'IPK mahasiswa berada di bawah 2.75 (rentang perlu perhatian akademik).', 'INITIAL', 'gpa', 'Batas bawah predikat Sangat Memuaskan SN-Dikti (2.75); status DRAFT simulasi.'),
  ('IPK_CUKUP', 'IPK Cukup / Baik (2.75 - 3.50)', 'IPK mahasiswa berada pada rentang 2.75 sampai 3.50.', 'INITIAL', 'gpa', 'Rentang Sangat Memuaskan SN-Dikti; status DRAFT simulasi.'),
  ('IPK_TINGGI', 'IPK Tinggi (> 3.50)', 'IPK mahasiswa berada di atas 3.50.', 'INITIAL', 'gpa', 'Rentang Pujian SN-Dikti; status DRAFT simulasi.'),
  ('KEHADIRAN_DI_BAWAH_STANDAR', 'Kehadiran Di Bawah Standar (< 75%)', 'Rata-rata kehadiran 4 semester kurang dari 75%.', 'INITIAL', 'attendance', 'Mengacu batas minimal umum keikutsertaan UAS 75%; status DRAFT simulasi.'),
  ('KEHADIRAN_MEMENUHI_STANDAR', 'Kehadiran Memenuhi Standar (>= 75%)', 'Rata-rata kehadiran 4 semester minimal 75%.', 'INITIAL', 'attendance', 'Memenuhi batas minimal umum keikutsertaan UAS 75%; status DRAFT simulasi.'),
  ('SE_RENDAH', 'Self-Efficacy Akademik Rendah (< 2.50)', 'Rata-rata skor kuesioner adaptasi TIASS di bawah titik tengah skala 1-4 (2.50).', 'INITIAL', 'self_efficacy', 'Titik tengah matematis skala Likert 1-4; definisi operasional DRAFT simulasi.'),
  ('SE_SEDANG', 'Self-Efficacy Akademik Sedang (2.50 - 3.24)', 'Rata-rata skor kuesioner adaptasi TIASS berada pada rentang 2.50 sampai 3.24.', 'INITIAL', 'self_efficacy', 'Definisi operasional skala Likert 1-4; DRAFT simulasi.'),
  ('SE_TINGGI', 'Self-Efficacy Akademik Tinggi (>= 3.25)', 'Rata-rata skor kuesioner adaptasi TIASS minimal 3.25.', 'INITIAL', 'self_efficacy', 'Kuartil atas skala Likert 1-4; definisi operasional DRAFT simulasi.'),
  ('INDIKASI_EVALUASI_PRIORITAS', 'Indikasi Evaluasi Akademik Prioritas', 'Kombinasi IPK perlu perhatian dan kehadiran di bawah standar.', 'DERIVED', NULL, 'Fakta turunan Tahap 1'),
  ('INDIKASI_PENDAMPINGAN_STRATEGI_STUDI', 'Indikasi Pendampingan Strategi Studi', 'IPK perlu perhatian meskipun kehadiran memenuhi standar.', 'DERIVED', NULL, 'Fakta turunan Tahap 1'),
  ('INDIKASI_PEMANTAUAN_KEHADIRAN', 'Indikasi Pemantauan Kehadiran', 'Kehadiran di bawah standar 75% pada mahasiswa ber-IPK cukup atau tinggi.', 'DERIVED', NULL, 'Fakta turunan Tahap 1'),
  ('INDIKASI_DUKUNGAN_SELF_EFFICACY', 'Indikasi Dukungan Self-Efficacy Akademik', 'Skor rata-rata kepercayaan diri akademik berada di bawah titik tengah skala.', 'DERIVED', NULL, 'Fakta turunan Tahap 1'),
  ('INDIKASI_KONDISI_BAIK', 'Indikasi Kondisi Akademik Baik', 'IPK, kehadiran, dan kepercayaan diri akademik berada pada kondisi baik.', 'DERIVED', NULL, 'Fakta turunan Tahap 1'),
  ('INDIKASI_KONSULTASI_BERKALA', 'Indikasi Konsultasi Akademik Berkala', 'Kondisi akademik cukup stabil dan memerlukan pemantauan berkala.', 'DERIVED', NULL, 'Fakta turunan Tahap 1'),
  ('GOAL_EVALUASI_AKADEMIK', 'Goal: Evaluasi Kinerja & Rencana Studi', 'Rekomendasi evaluasi kinerja akademik dan rencana studi.', 'GOAL', NULL, 'Fakta tujuan Tahap 2'),
  ('GOAL_PEMANTAUAN_KEHADIRAN', 'Goal: Pemantauan Kehadiran Perkuliahan', 'Rekomendasi pemantauan kehadiran dan keterlibatan perkuliahan.', 'GOAL', NULL, 'Fakta tujuan Tahap 2'),
  ('GOAL_STRATEGI_BELAJAR', 'Goal: Pendampingan Strategi Belajar', 'Rekomendasi pendampingan strategi belajar akademik.', 'GOAL', NULL, 'Fakta tujuan Tahap 2'),
  ('GOAL_DUKUNGAN_SELF_EFFICACY', 'Goal: Penguatan Kepercayaan Diri Akademik', 'Rekomendasi dukungan penguatan academic self-efficacy.', 'GOAL', NULL, 'Fakta tujuan Tahap 2'),
  ('GOAL_KONSULTASI_TERPADU', 'Goal: Konsultasi Akademik Terpadu', 'Rekomendasi konsultasi terpadu bersama Dosen PA.', 'GOAL', NULL, 'Fakta tujuan Tahap 2'),
  ('GOAL_PEMELIHARAAN_PRESTASI', 'Goal: Pemeliharaan & Pengayaan Akademik', 'Rekomendasi pemeliharaan capaian dan pengayaan akademik.', 'GOAL', NULL, 'Fakta tujuan Tahap 2')
ON CONFLICT (fact_code) DO UPDATE
  SET fact_name = EXCLUDED.fact_name,
      description = EXCLUDED.description,
      fact_type = EXCLUDED.fact_type,
      source_variable = EXCLUDED.source_variable,
      evidence_note = EXCLUDED.evidence_note;

INSERT INTO public.fc_recommendations (
  recommendation_code, title, category, description, action_steps, trigger_fact_id, priority_order
)
VALUES
  (
    'REC_KONSULTASI_TERPADU',
    'Konsultasi Akademik Terpadu Prioritas',
    'Konsultasi Terpadu',
    'Data akademik menunjukkan kebutuhan evaluasi menyeluruh bersama Dosen PA mencakup capaian studi, kehadiran, dan kepercayaan diri akademik.',
    '["Jadwalkan sesi bimbingan tatap muka bersama Dosen PA dalam 1-2 minggu.", "Tinjau mata kuliah dengan capaian rendah dan rencana perbaikan studi.", "Identifikasi kendala akademik maupun non-akademik secara suportif tanpa menghakimi."]'::jsonb,
    (SELECT id FROM public.fc_facts WHERE fact_code = 'GOAL_KONSULTASI_TERPADU'),
    10
  ),
  (
    'REC_EVALUASI_AKADEMIK',
    'Evaluasi Kinerja & Rencana Studi',
    'Evaluasi Akademik',
    'IPK berada di bawah 2.75 sehingga mahasiswa disarankan meninjau ulang capaian mata kuliah dan strategi penyelesaian studi bersama Dosen PA.',
    '["Review transkrip nilai semester 1-4 untuk memetakan mata kuliah yang perlu diperkuat atau diulang.", "Prioritaskan pendampingan pada mata kuliah inti atau prasyarat dalam paket semester berjalan.", "Susun target capaian IPK realistis bersama Dosen PA."]'::jsonb,
    (SELECT id FROM public.fc_facts WHERE fact_code = 'GOAL_EVALUASI_AKADEMIK'),
    20
  ),
  (
    'REC_PEMANTAUAN_KEHADIRAN',
    'Pemantauan Kehadiran & Keterlibatan Perkuliahan',
    'Pemantauan Kehadiran',
    'Rata-rata kehadiran berada di bawah standar 75%. Perlu klarifikasi dan pemantauan berkala agar mahasiswa memenuhi syarat evaluasi perkuliahan.',
    '["Klarifikasi kendala kehadiran secara objektif (jadwal, kesehatan, transportasi, atau pekerjaan).", "Lakukan pemantauan presensi setiap pertengahan semester.", "Koordinasikan dengan dosen pengampu bila ada ketentuan tugas pengganti atau batas minimal UAS."]'::jsonb,
    (SELECT id FROM public.fc_facts WHERE fact_code = 'GOAL_PEMANTAUAN_KEHADIRAN'),
    30
  ),
  (
    'REC_STRATEGI_BELAJAR',
    'Pendampingan Strategi Belajar Akademik',
    'Strategi Belajar',
    'Kehadiran perkuliahan memenuhi standar, namun IPK masih perlu perhatian. Pendampingan difokuskan pada efektivitas metode belajar dan persiapan evaluasi.',
    '["Evaluasi cara mencatat, mengulang materi, dan persiapan kuis/ujian.", "Arahkan mahasiswa mengikuti klinik belajar, asistensi, atau kelompok belajar terarah.", "Pantau hasil evaluasi tengah semester (UTS) lebih awal."]'::jsonb,
    (SELECT id FROM public.fc_facts WHERE fact_code = 'GOAL_STRATEGI_BELAJAR'),
    40
  ),
  (
    'REC_DUKUNGAN_SELF_EFFICACY',
    'Penguatan Kepercayaan Diri Akademik',
    'Self-Efficacy Akademik',
    'Skor Academic Self-Efficacy berada di bawah titik tengah skala (< 2.50). Mahasiswa dapat dibantu membangun keyakinan diri dalam menyelesaikan tugas akademik.',
    '["Berikan umpan balik bertahap dan konstruktif atas tugas atau kemajuan studi.", "Dorong keterlibatan bertahap dalam diskusi kelas dan konsultasi rutin dengan Dosen PA.", "Perhatikan skor dimensi TIASS terendah mahasiswa sebagai bahan diskusi bimbingan."]'::jsonb,
    (SELECT id FROM public.fc_facts WHERE fact_code = 'GOAL_DUKUNGAN_SELF_EFFICACY'),
    50
  ),
  (
    'REC_PEMELIHARAAN_PRESTASI',
    'Pemeliharaan Capaian & Pengayaan Akademik',
    'Pemeliharaan & Pengayaan',
    'Indikator IPK, kehadiran, dan kepercayaan diri akademik berada pada kondisi baik. Pendampingan diarahkan pada pemeliharaan konsistensi dan pengembangan potensi.',
    '["Pertahankan ritme belajar dan kehadiran yang sudah baik.", "Arahkan mahasiswa pada kegiatan pengayaan seperti asisten praktikum, riset dosen, atau lomba akademik.", "Lakukan konsultasi rutin terjadwal setiap awal semester."]'::jsonb,
    (SELECT id FROM public.fc_facts WHERE fact_code = 'GOAL_PEMELIHARAAN_PRESTASI'),
    60
  )
ON CONFLICT (recommendation_code) DO UPDATE
  SET title = EXCLUDED.title,
      category = EXCLUDED.category,
      description = EXCLUDED.description,
      action_steps = EXCLUDED.action_steps,
      trigger_fact_id = EXCLUDED.trigger_fact_id,
      priority_order = EXCLUDED.priority_order;
