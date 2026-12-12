// Pure Dart catalog and fact extractor for Guided Expert Consultation
// (Konsultasi Akademik Terpandu).

class ConsultationOption {
  const ConsultationOption({
    required this.code,
    required this.label,
    this.factCode,
  });

  final String code;
  final String label;

  /// Symbolic fact code added to Working Memory when selected.
  /// `null` means unknown / skipped and emits NO fact.
  final String? factCode;
}

class ConsultationQuestion {
  const ConsultationQuestion({
    required this.id,
    required this.topic,
    required this.prompt,
    required this.options,
  });

  final String id;
  final String topic;
  final String prompt;
  final List<ConsultationOption> options;
}

class ConsultationQuestionCatalog {
  const ConsultationQuestionCatalog._();

  static const List<ConsultationQuestion> questions = [
    ConsultationQuestion(
      id: 'Q1',
      topic: 'Tingkat Kesulitan Mata Kuliah',
      prompt:
          'Apakah mahasiswa merasa tingkat kesulitan atau kepadatan materi mata kuliah pada paket semester berjalan menjadi kendala utama studi?',
      options: [
        ConsultationOption(
          code: 'Q1_YA',
          label: 'Ya, ada mata kuliah yang menjadi kendala utama',
          factCode: 'KONSULTASI_KENDALA_BEBAN_SKS',
        ),
        ConsultationOption(
          code: 'Q1_TIDAK',
          label: 'Tidak, materi mata kuliah masih dapat diikuti',
          factCode: 'KONSULTASI_BEBAN_SKS_TERKENDALI',
        ),
        ConsultationOption(
          code: 'Q1_SKIP',
          label: 'Belum dapat dipastikan / Lewati',
        ),
      ],
    ),
    ConsultationQuestion(
      id: 'Q2',
      topic: 'Rencana Perbaikan Studi',
      prompt:
          'Apakah mahasiswa sudah memiliki rencana perbaikan nilai atau strategi penyelesaian mata kuliah prioritas untuk semester ini?',
      options: [
        ConsultationOption(
          code: 'Q2_BELUM',
          label: 'Belum memiliki rencana terstruktur',
          factCode: 'KONSULTASI_BELUM_ADA_RENCANA_STUDI',
        ),
        ConsultationOption(
          code: 'Q2_SUDAH',
          label: 'Sudah memiliki rencana studi',
          factCode: 'KONSULTASI_SUDAH_ADA_RENCANA_STUDI',
        ),
        ConsultationOption(
          code: 'Q2_SKIP',
          label: 'Belum dapat dipastikan / Lewati',
        ),
      ],
    ),
    ConsultationQuestion(
      id: 'Q3',
      topic: 'Konteks Kehadiran Perkuliahan',
      prompt:
          'Apakah terdapat kendala praktis yang memengaruhi kehadiran atau keterlibatan perkuliahan (misalnya bentrok jadwal, pekerjaan, atau transportasi)?',
      options: [
        ConsultationOption(
          code: 'Q3_YA',
          label: 'Ya, terdapat kendala praktis',
          factCode: 'KONSULTASI_KENDALA_PRAKTIS_KEHADIRAN',
        ),
        ConsultationOption(
          code: 'Q3_TIDAK',
          label: 'Tidak ada kendala praktis',
          factCode: 'KONSULTASI_TANPA_KENDALA_PRAKTIS',
        ),
        ConsultationOption(
          code: 'Q3_SKIP',
          label: 'Belum dapat dipastikan / Lewati',
        ),
      ],
    ),
    ConsultationQuestion(
      id: 'Q4',
      topic: 'Kesiapan Pendampingan',
      prompt:
          'Apakah mahasiswa bersedia mengikuti pendampingan akademik terjadwal atau klinik belajar/asistensi?',
      options: [
        ConsultationOption(
          code: 'Q4_BERSEDIA',
          label: 'Bersedia mengikuti pendampingan terjadwal',
          factCode: 'KONSULTASI_BERSEDIA_PENDAMPINGAN',
        ),
        ConsultationOption(
          code: 'Q4_JADWAL',
          label: 'Perlu penyesuaian jadwal terlebih dahulu',
          factCode: 'KONSULTASI_PERLU_PENYESUAIAN_JADWAL',
        ),
        ConsultationOption(
          code: 'Q4_SKIP',
          label: 'Belum dapat dipastikan / Lewati',
        ),
      ],
    ),
    ConsultationQuestion(
      id: 'Q5',
      topic: 'Pengayaan Akademik',
      prompt:
          'Apakah mahasiswa tertarik mengikuti program pengayaan akademik (asisten praktikum, riset dosen, atau kompetisi ilmiah)?',
      options: [
        ConsultationOption(
          code: 'Q5_MINAT',
          label: 'Ya, berminat mengikuti pengayaan',
          factCode: 'KONSULTASI_MINAT_PENGAYAAN',
        ),
        ConsultationOption(
          code: 'Q5_RUTIN',
          label: 'Fokus mempertahankan studi rutin',
          factCode: 'KONSULTASI_FOKUS_STUDI_RUTIN',
        ),
        ConsultationOption(
          code: 'Q5_SKIP',
          label: 'Belum dapat dipastikan / Lewati',
        ),
      ],
    ),
  ];

  /// Converts selected option codes into symbolic facts.
  /// Unanswered or skipped questions emit NO facts (never treated as negative).
  static List<String> extractFacts(Map<String, String?> selectedOptionCodes) {
    final facts = <String>[];
    for (final question in questions) {
      final selectedCode = selectedOptionCodes[question.id];
      if (selectedCode == null) continue;
      for (final option in question.options) {
        if (option.code == selectedCode && option.factCode != null) {
          facts.add(option.factCode!);
          break;
        }
      }
    }
    return List.unmodifiable(facts);
  }
}
