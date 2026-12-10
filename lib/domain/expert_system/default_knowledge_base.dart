import 'fc_models.dart';

/// Default simulation Knowledge Base (`DRAFT / SIMULATION ONLY`).
///
/// Serves as both the offline/fallback knowledge base and the reference seed
/// aligned with `supabase/forward_chaining_schema.sql`.
class DefaultKnowledgeBase {
  const DefaultKnowledgeBase._();

  static const KnowledgeBase simulationDraft = KnowledgeBase(
    version: 'v1.0-sim',
    isSimulationMode: true,
    validationNote:
        'DRAFT / SIMULATION ONLY — Aturan dan ambang batas belum divalidasi oleh Dosen PA / Pakar.',
    facts: [
      Fact(
        code: 'IPK_PERLU_PERHATIAN',
        name: 'IPK Perlu Perhatian (< 2.75)',
        description:
            'IPK mahasiswa berada di bawah 2.75 (rentang perlu perhatian akademik).',
        type: FactType.initial,
        sourceVariable: 'gpa',
        evidenceNote:
            'Mengacu batas bawah predikat Sangat Memuaskan SN-Dikti (2.75); status DRAFT simulasi.',
      ),
      Fact(
        code: 'IPK_CUKUP',
        name: 'IPK Cukup / Baik (2.75 – 3.50)',
        description: 'IPK mahasiswa berada pada rentang 2.75 sampai 3.50.',
        type: FactType.initial,
        sourceVariable: 'gpa',
        evidenceNote: 'Rentang Sangat Memuaskan SN-Dikti; status DRAFT simulasi.',
      ),
      Fact(
        code: 'IPK_TINGGI',
        name: 'IPK Tinggi (> 3.50)',
        description: 'IPK mahasiswa berada di atas 3.50.',
        type: FactType.initial,
        sourceVariable: 'gpa',
        evidenceNote: 'Rentang Pujian SN-Dikti; status DRAFT simulasi.',
      ),
      Fact(
        code: 'KEHADIRAN_DI_BAWAH_STANDAR',
        name: 'Kehadiran Di Bawah Standar (< 75%)',
        description: 'Rata-rata kehadiran 4 semester kurang dari 75%.',
        type: FactType.initial,
        sourceVariable: 'attendance',
        evidenceNote:
            'Batas minimal umum keikutsertaan UAS (75%); status DRAFT simulasi.',
      ),
      Fact(
        code: 'KEHADIRAN_MEMENUHI_STANDAR',
        name: 'Kehadiran Memenuhi Standar (>= 75%)',
        description: 'Rata-rata kehadiran 4 semester minimal 75%.',
        type: FactType.initial,
        sourceVariable: 'attendance',
        evidenceNote:
            'Memenuhi batas minimal umum keikutsertaan UAS (75%); status DRAFT simulasi.',
      ),
      Fact(
        code: 'SE_RENDAH',
        name: 'Self-Efficacy Akademik Rendah (< 2.50)',
        description:
            'Rata-rata skor adaptasi TIASS berada di bawah titik tengah skala 1–4 (2.50).',
        type: FactType.initial,
        sourceVariable: 'self_efficacy',
        evidenceNote:
            'Titik tengah matematis skala Likert 1–4; definisi operasional DRAFT simulasi.',
      ),
      Fact(
        code: 'SE_SEDANG',
        name: 'Self-Efficacy Akademik Sedang (2.50 – 3.24)',
        description:
            'Rata-rata skor adaptasi TIASS berada pada rentang 2.50 sampai 3.24.',
        type: FactType.initial,
        sourceVariable: 'self_efficacy',
        evidenceNote: 'Definisi operasional skala Likert 1–4; DRAFT simulasi.',
      ),
      Fact(
        code: 'SE_TINGGI',
        name: 'Self-Efficacy Akademik Tinggi (>= 3.25)',
        description: 'Rata-rata skor adaptasi TIASS minimal 3.25.',
        type: FactType.initial,
        sourceVariable: 'self_efficacy',
        evidenceNote:
            'Kuartil atas skala Likert 1–4; definisi operasional DRAFT simulasi.',
      ),
      Fact(
        code: 'INDIKASI_EVALUASI_PRIORITAS',
        name: 'Indikasi Evaluasi Akademik Prioritas',
        description:
            'Kombinasi IPK perlu perhatian dan kehadiran di bawah standar.',
        type: FactType.derived,
      ),
      Fact(
        code: 'INDIKASI_PENDAMPINGAN_STRATEGI_STUDI',
        name: 'Indikasi Pendampingan Strategi Studi',
        description:
            'IPK perlu perhatian meskipun kehadiran memenuhi standar.',
        type: FactType.derived,
      ),
      Fact(
        code: 'INDIKASI_PEMANTAUAN_KEHADIRAN',
        name: 'Indikasi Pemantauan Kehadiran',
        description:
            'Kehadiran di bawah standar 75% pada mahasiswa ber-IPK cukup atau tinggi.',
        type: FactType.derived,
      ),
      Fact(
        code: 'INDIKASI_DUKUNGAN_SELF_EFFICACY',
        name: 'Indikasi Dukungan Self-Efficacy Akademik',
        description:
            'Skor rata-rata kepercayaan diri akademik berada di bawah titik tengah skala.',
        type: FactType.derived,
      ),
      Fact(
        code: 'INDIKASI_KONDISI_BAIK',
        name: 'Indikasi Kondisi Akademik Baik',
        description:
            'IPK, kehadiran, dan kepercayaan diri akademik berada pada kondisi baik.',
        type: FactType.derived,
      ),
      Fact(
        code: 'INDIKASI_KONSULTASI_BERKALA',
        name: 'Indikasi Konsultasi Akademik Berkala',
        description:
            'Kondisi akademik cukup stabil dan memerlukan pemantauan berkala.',
        type: FactType.derived,
      ),
      Fact(
        code: 'GOAL_KONSULTASI_TERPADU',
        name: 'Goal: Konsultasi Akademik Terpadu',
        description: 'Rekomendasi konsultasi terpadu bersama Dosen PA.',
        type: FactType.goal,
      ),
      Fact(
        code: 'GOAL_EVALUASI_AKADEMIK',
        name: 'Goal: Evaluasi Kinerja & Rencana Studi',
        description: 'Rekomendasi evaluasi kinerja akademik dan rencana studi.',
        type: FactType.goal,
      ),
      Fact(
        code: 'GOAL_PEMANTAUAN_KEHADIRAN',
        name: 'Goal: Pemantauan Kehadiran Perkuliahan',
        description:
            'Rekomendasi pemantauan kehadiran dan keterlibatan perkuliahan.',
        type: FactType.goal,
      ),
      Fact(
        code: 'GOAL_STRATEGI_BELAJAR',
        name: 'Goal: Pendampingan Strategi Belajar',
        description: 'Rekomendasi pendampingan strategi belajar akademik.',
        type: FactType.goal,
      ),
      Fact(
        code: 'GOAL_DUKUNGAN_SELF_EFFICACY',
        name: 'Goal: Penguatan Kepercayaan Diri Akademik',
        description:
            'Rekomendasi dukungan penguatan academic self-efficacy.',
        type: FactType.goal,
      ),
      Fact(
        code: 'GOAL_PEMELIHARAAN_PRESTASI',
        name: 'Goal: Pemeliharaan & Pengayaan Akademik',
        description:
            'Rekomendasi pemeliharaan capaian dan pengayaan akademik.',
        type: FactType.goal,
      ),
    ],
    rules: [
      // Tahap 1: Fakta Awal -> Fakta Turunan (DERIVED)
      ExpertRule(
        code: 'R01',
        name: 'Indikasi Evaluasi Prioritas',
        description:
            'Jika IPK perlu perhatian dan kehadiran di bawah standar, maka muncul indikasi evaluasi prioritas.',
        conditions: ['IPK_PERLU_PERHATIAN', 'KEHADIRAN_DI_BAWAH_STANDAR'],
        conclusions: ['INDIKASI_EVALUASI_PRIORITAS'],
        priorityOrder: 10,
      ),
      ExpertRule(
        code: 'R02',
        name: 'Indikasi Pendampingan Strategi Studi',
        description:
            'Jika IPK perlu perhatian namun kehadiran memenuhi standar, maka fokus ke strategi studi.',
        conditions: ['IPK_PERLU_PERHATIAN', 'KEHADIRAN_MEMENUHI_STANDAR'],
        conclusions: ['INDIKASI_PENDAMPINGAN_STRATEGI_STUDI'],
        priorityOrder: 20,
      ),
      ExpertRule(
        code: 'R03',
        name: 'Indikasi Pemantauan Kehadiran (IPK Cukup)',
        description:
            'Jika IPK cukup tetapi kehadiran di bawah standar, maka perlu pemantauan kehadiran.',
        conditions: ['IPK_CUKUP', 'KEHADIRAN_DI_BAWAH_STANDAR'],
        conclusions: ['INDIKASI_PEMANTAUAN_KEHADIRAN'],
        priorityOrder: 30,
      ),
      ExpertRule(
        code: 'R04',
        name: 'Indikasi Pemantauan Kehadiran (IPK Tinggi)',
        description:
            'Jika IPK tinggi tetapi kehadiran di bawah standar, tetap perlu klarifikasi kehadiran.',
        conditions: ['IPK_TINGGI', 'KEHADIRAN_DI_BAWAH_STANDAR'],
        conclusions: ['INDIKASI_PEMANTAUAN_KEHADIRAN'],
        priorityOrder: 40,
      ),
      ExpertRule(
        code: 'R05',
        name: 'Indikasi Dukungan Self-Efficacy',
        description:
            'Jika skor rata-rata Self-Efficacy rendah, maka muncul indikasi dukungan kepercayaan diri akademik.',
        conditions: ['SE_RENDAH'],
        conclusions: ['INDIKASI_DUKUNGAN_SELF_EFFICACY'],
        priorityOrder: 50,
      ),
      ExpertRule(
        code: 'R06',
        name: 'Indikasi Kondisi Baik (SE Tinggi)',
        description:
            'Jika IPK tinggi, kehadiran memenuhi standar, dan SE tinggi, maka kondisi akademik baik.',
        conditions: ['IPK_TINGGI', 'KEHADIRAN_MEMENUHI_STANDAR', 'SE_TINGGI'],
        conclusions: ['INDIKASI_KONDISI_BAIK'],
        priorityOrder: 60,
      ),
      ExpertRule(
        code: 'R07',
        name: 'Indikasi Kondisi Baik (SE Sedang)',
        description:
            'Jika IPK tinggi, kehadiran memenuhi standar, dan SE sedang, maka kondisi akademik baik.',
        conditions: ['IPK_TINGGI', 'KEHADIRAN_MEMENUHI_STANDAR', 'SE_SEDANG'],
        conclusions: ['INDIKASI_KONDISI_BAIK'],
        priorityOrder: 65,
      ),
      ExpertRule(
        code: 'R08',
        name: 'Indikasi Konsultasi Berkala (SE Tinggi)',
        description:
            'Jika IPK cukup, kehadiran memenuhi standar, dan SE tinggi, maka cukup konsultasi berkala.',
        conditions: ['IPK_CUKUP', 'KEHADIRAN_MEMENUHI_STANDAR', 'SE_TINGGI'],
        conclusions: ['INDIKASI_KONSULTASI_BERKALA'],
        priorityOrder: 70,
      ),
      ExpertRule(
        code: 'R09',
        name: 'Indikasi Konsultasi Berkala (SE Sedang)',
        description:
            'Jika IPK cukup, kehadiran memenuhi standar, dan SE sedang, maka cukup konsultasi berkala.',
        conditions: ['IPK_CUKUP', 'KEHADIRAN_MEMENUHI_STANDAR', 'SE_SEDANG'],
        conclusions: ['INDIKASI_KONSULTASI_BERKALA'],
        priorityOrder: 75,
      ),

      // Tahap 2: Fakta Turunan -> Fakta Tujuan (GOAL)
      ExpertRule(
        code: 'R10',
        name: 'Rekomendasi Konsultasi Terpadu',
        description:
            'Jika ada indikasi evaluasi prioritas sekaligus dukungan self-efficacy, rekomendasikan konsultasi terpadu.',
        conditions: [
          'INDIKASI_EVALUASI_PRIORITAS',
          'INDIKASI_DUKUNGAN_SELF_EFFICACY',
        ],
        conclusions: [
          'GOAL_KONSULTASI_TERPADU',
          'GOAL_EVALUASI_AKADEMIK',
          'GOAL_PEMANTAUAN_KEHADIRAN',
          'GOAL_DUKUNGAN_SELF_EFFICACY',
        ],
        priorityOrder: 100,
      ),
      ExpertRule(
        code: 'R11',
        name: 'Rekomendasi Evaluasi Prioritas',
        description:
            'Jika ada indikasi evaluasi prioritas, rekomendasikan evaluasi kinerja dan pemantauan kehadiran.',
        conditions: ['INDIKASI_EVALUASI_PRIORITAS'],
        conclusions: ['GOAL_EVALUASI_AKADEMIK', 'GOAL_PEMANTAUAN_KEHADIRAN'],
        priorityOrder: 110,
      ),
      ExpertRule(
        code: 'R12',
        name: 'Rekomendasi Pendampingan Strategi Belajar',
        description:
            'Jika ada indikasi pendampingan strategi studi, rekomendasikan evaluasi kinerja dan strategi belajar.',
        conditions: ['INDIKASI_PENDAMPINGAN_STRATEGI_STUDI'],
        conclusions: ['GOAL_EVALUASI_AKADEMIK', 'GOAL_STRATEGI_BELAJAR'],
        priorityOrder: 120,
      ),
      ExpertRule(
        code: 'R13',
        name: 'Rekomendasi Pemantauan Kehadiran',
        description:
            'Jika ada indikasi pemantauan kehadiran, rekomendasikan pemantauan presensi.',
        conditions: ['INDIKASI_PEMANTAUAN_KEHADIRAN'],
        conclusions: ['GOAL_PEMANTAUAN_KEHADIRAN'],
        priorityOrder: 130,
      ),
      ExpertRule(
        code: 'R14',
        name: 'Rekomendasi Dukungan Self-Efficacy',
        description:
            'Jika ada indikasi dukungan self-efficacy, rekomendasikan penguatan kepercayaan diri akademik.',
        conditions: ['INDIKASI_DUKUNGAN_SELF_EFFICACY'],
        conclusions: ['GOAL_DUKUNGAN_SELF_EFFICACY'],
        priorityOrder: 140,
      ),
      ExpertRule(
        code: 'R15',
        name: 'Rekomendasi Pemeliharaan Prestasi (Kondisi Baik)',
        description:
            'Jika kondisi akademik baik, rekomendasikan pemeliharaan dan pengayaan akademik.',
        conditions: ['INDIKASI_KONDISI_BAIK'],
        conclusions: ['GOAL_PEMELIHARAAN_PRESTASI'],
        priorityOrder: 150,
      ),
      ExpertRule(
        code: 'R16',
        name: 'Rekomendasi Pemeliharaan (Konsultasi Berkala)',
        description:
            'Jika kondisi akademik cukup stabil, rekomendasikan pemeliharaan dan konsultasi berkala.',
        conditions: ['INDIKASI_KONSULTASI_BERKALA'],
        conclusions: ['GOAL_PEMELIHARAAN_PRESTASI'],
        priorityOrder: 160,
      ),
    ],
    recommendations: [
      Recommendation(
        code: 'REC_KONSULTASI_TERPADU',
        title: 'Konsultasi Akademik Terpadu Prioritas',
        category: 'Konsultasi Terpadu',
        description:
            'Data akademik menunjukkan kebutuhan evaluasi menyeluruh bersama Dosen PA mencakup capaian studi, kehadiran, dan kepercayaan diri akademik.',
        actionSteps: [
          'Jadwalkan sesi bimbingan tatap muka bersama Dosen PA dalam 1–2 minggu.',
          'Tinjau mata kuliah dengan capaian rendah dan rencana perbaikan studi.',
          'Identifikasi kendala akademik maupun non-akademik secara suportif tanpa menghakimi.',
        ],
        triggerFactCode: 'GOAL_KONSULTASI_TERPADU',
        priorityOrder: 10,
      ),
      Recommendation(
        code: 'REC_EVALUASI_AKADEMIK',
        title: 'Evaluasi Kinerja & Rencana Studi',
        category: 'Evaluasi Akademik',
        description:
            'IPK berada di bawah 2.75 sehingga mahasiswa disarankan meninjau ulang beban SKS dan strategi penyelesaian mata kuliah bersama Dosen PA.',
        actionSteps: [
          'Review transkrip nilai semester 1–4 untuk memetakan mata kuliah yang perlu diperkuat.',
          'Sesuaikan pengambilan jumlah SKS pada semester berjalan.',
          'Susun target capaian IPK realistis bersama Dosen PA.',
        ],
        triggerFactCode: 'GOAL_EVALUASI_AKADEMIK',
        priorityOrder: 20,
      ),
      Recommendation(
        code: 'REC_PEMANTAUAN_KEHADIRAN',
        title: 'Pemantauan Kehadiran & Keterlibatan Perkuliahan',
        category: 'Pemantauan Kehadiran',
        description:
            'Rata-rata kehadiran berada di bawah standar 75%. Perlu klarifikasi dan pemantauan berkala agar mahasiswa memenuhi syarat evaluasi perkuliahan.',
        actionSteps: [
          'Klarifikasi kendala kehadiran secara objektif (jadwal, kesehatan, transportasi, atau pekerjaan).',
          'Lakukan pemantauan presensi setiap pertengahan semester.',
          'Koordinasikan dengan dosen pengampu bila ada ketentuan batas minimal kehadiran UAS.',
        ],
        triggerFactCode: 'GOAL_PEMANTAUAN_KEHADIRAN',
        priorityOrder: 30,
      ),
      Recommendation(
        code: 'REC_STRATEGI_BELAJAR',
        title: 'Pendampingan Strategi Belajar Akademik',
        category: 'Strategi Belajar',
        description:
            'Kehadiran perkuliahan memenuhi standar, namun IPK masih perlu perhatian. Pendampingan difokuskan pada efektivitas metode belajar dan persiapan evaluasi.',
        actionSteps: [
          'Evaluasi cara mencatat, mengulang materi, dan persiapan kuis/ujian.',
          'Arahkan mahasiswa mengikuti asistensi atau kelompok belajar terarah.',
          'Pantau hasil evaluasi tengah semester (UTS) lebih awal.',
        ],
        triggerFactCode: 'GOAL_STRATEGI_BELAJAR',
        priorityOrder: 40,
      ),
      Recommendation(
        code: 'REC_DUKUNGAN_SELF_EFFICACY',
        title: 'Penguatan Kepercayaan Diri Akademik',
        category: 'Self-Efficacy Akademik',
        description:
            'Skor Academic Self-Efficacy berada di bawah titik tengah skala (< 2.50). Mahasiswa dapat dibantu membangun keyakinan diri dalam menyelesaikan tugas akademik.',
        actionSteps: [
          'Berikan umpan balik bertahap dan konstruktif atas tugas atau kemajuan studi.',
          'Dorong keterlibatan bertahap dalam diskusi kelas dan konsultasi rutin dengan Dosen PA.',
          'Perhatikan skor dimensi TIASS terendah mahasiswa sebagai bahan diskusi bimbingan.',
        ],
        triggerFactCode: 'GOAL_DUKUNGAN_SELF_EFFICACY',
        priorityOrder: 50,
      ),
      Recommendation(
        code: 'REC_PEMELIHARAAN_PRESTASI',
        title: 'Pemeliharaan Capaian & Pengayaan Akademik',
        category: 'Pemeliharaan & Pengayaan',
        description:
            'Indikator IPK, kehadiran, dan kepercayaan diri akademik berada pada kondisi baik/cukup stabil. Pendampingan diarahkan pada pemeliharaan konsistensi.',
        actionSteps: [
          'Pertahankan ritme belajar dan kehadiran yang sudah baik.',
          'Arahkan mahasiswa pada kegiatan pengayaan seperti asisten praktikum, riset dosen, atau lomba akademik.',
          'Lakukan konsultasi rutin terjadwal setiap awal semester.',
        ],
        triggerFactCode: 'GOAL_PEMELIHARAAN_PRESTASI',
        priorityOrder: 60,
      ),
    ],
  );
}
