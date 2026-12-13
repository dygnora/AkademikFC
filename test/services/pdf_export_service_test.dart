import 'dart:typed_data';

import 'package:akademikfc/core/constants/app_constants.dart';
import 'package:akademikfc/domain/expert_system/fc_models.dart';
import 'package:akademikfc/domain/expert_system/forward_chaining_engine.dart';
import 'package:akademikfc/models/analysis_history_item.dart';
import 'package:akademikfc/models/consultation_record.dart';
import 'package:akademikfc/models/respondent_fc_candidate.dart';
import 'package:akademikfc/services/pdf_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pdfService = PdfExportService();
  const engine = ForwardChainingEngine();

  RespondentFcCandidate makeCandidate({bool eligible = true}) {
    final fc = eligible
        ? engine.evaluateInput(
            const AcademicInput(gpa: 2.40, attendance: 68.0, selfEfficacy: 2.20),
          )
        : null;
    return RespondentFcCandidate(
      respondentId: 'resp-1',
      respondentCode: 'R-001',
      fullName: 'Siti Rahmawati',
      nim: '1124160001',
      classType: ClassType.reguler,
      cohortYear: 2024,
      studyProgramId: 'sp-1',
      studyProgramName: 'Teknik Informatika',
      concentrationId: 'c-1',
      concentrationName: 'Software Engineering',
      assessmentSubmissionId: 'sub-1',
      instrumentId: 'inst-1',
      gpa: eligible ? 2.40 : null,
      assessmentStatus: AssessmentStatus.submitted,
      completedSemesters: eligible ? 4 : 2,
      attendanceAverage: eligible ? 68.0 : null,
      attendanceCompletionStatus:
          eligible ? AttendanceStatus.complete : AttendanceStatus.inProgress,
      selfEfficacyScore: eligible ? 2.20 : null,
      dimensionScores: const {'D1': 2.3, 'D2': 2.1},
      answeredQuestionsCount: eligible ? 16 : 8,
      totalActiveQuestionsCount: 16,
      eligibilityIssues:
          eligible ? const [] : const ['Kehadiran belum genap 4 semester.'],
      fcResult: fc,
    );
  }

  void expectValidPdf(Uint8List bytes) {
    expect(bytes.length, greaterThan(500));
    final header = String.fromCharCodes(bytes.sublist(0, 5));
    expect(header, '%PDF-');
  }

  group('PdfExportService', () {
    test('1. builds Analysis Report with complete data & technical appendix',
        () async {
      final candidate = makeCandidate();
      final bytesNoAppendix = await pdfService.buildAnalysisReportPdf(
        activeCandidate: candidate,
        createdByName: 'Dr. Moh. Ramaddan Julianti, M.T',
        includeTechnicalAppendix: false,
      );
      final bytesWithAppendix = await pdfService.buildAnalysisReportPdf(
        activeCandidate: candidate,
        createdByName: 'Dr. Moh. Ramaddan Julianti, M.T',
        includeTechnicalAppendix: true,
      );

      expectValidPdf(bytesNoAppendix);
      expectValidPdf(bytesWithAppendix);
      expect(bytesWithAppendix.length, greaterThan(bytesNoAppendix.length));
    });

    test('2. builds Analysis Report from legacy snapshot without backfilling',
        () async {
      final legacySnapshot = AnalysisHistoryItem(
        id: 'snap-legacy-1',
        respondentId: 'resp-1',
        respondentCode: 'R-001',
        fullName: 'Siti Rahmawati',
        nim: '1124160001',
        studyProgramName: 'Teknik Informatika',
        gpa: 2.65,
        attendanceAverage: 72.0,
        selfEfficacyScore: 2.40,
        resultStatus: InferenceStatus.complete,
        initialFacts: const ['IPK_PERLU_PERHATIAN'],
        derivedFacts: const ['INDIKASI_EVALUASI_PRIORITAS'],
        firedRuleCodes: const ['R01', 'R11'],
        recommendationTitles: const ['Evaluasi Kinerja & Rencana Studi'],
        kbVersion: 'v1.0',
        analyzedAt: DateTime(2026, 12, 10, 9, 30),
      );

      final bytes = await pdfService.buildAnalysisReportPdf(
        snapshot: legacySnapshot,
        createdByName: 'Dosen PA',
        includeTechnicalAppendix: true,
      );
      expectValidPdf(bytes);
    });

    test('3. builds Consultation Report for single session (complete & minimal)',
        () async {
      final student = makeCandidate();
      final completeRecord = ConsultationRecord(
        id: 'cons-1',
        respondentId: student.respondentId,
        studentName: student.fullName,
        nim: student.nim,
        advisorName: 'Dr. Andi Wijaya',
        consultationDate: DateTime(2026, 12, 12, 14, 0),
        notes: 'Mahasiswa menyampaikan kesulitan pada mata kuliah pemrograman.',
        followUpStatus: ConsultationFollowUpStatus.inProgress,
        agreedActions: 'Mengikuti asistensi mingguan sebelum UTS.',
        nextConsultationDate: DateTime(2026, 12, 26),
      );
      final minimalRecord = ConsultationRecord(
        id: 'cons-2',
        respondentId: student.respondentId,
        studentName: student.fullName,
        nim: student.nim,
        advisorName: 'Dr. Andi Wijaya',
        consultationDate: DateTime(2026, 12, 12, 15, 0),
        notes: 'Diskusi singkat awal semester.',
        followUpStatus: ConsultationFollowUpStatus.scheduled,
      );

      expectValidPdf(
        await pdfService.buildConsultationReportPdf(
          student: student,
          record: completeRecord,
          createdByName: 'Dr. Andi Wijaya',
        ),
      );
      expectValidPdf(
        await pdfService.buildConsultationReportPdf(
          student: student,
          record: minimalRecord,
          createdByName: 'Dr. Andi Wijaya',
        ),
      );
    });

    test('4. builds History Report with 0 consultation records', () async {
      final student = makeCandidate();
      final analysis = AnalysisHistoryItem(
        id: 'snap-1',
        respondentId: student.respondentId,
        respondentCode: student.respondentCode,
        fullName: student.fullName,
        nim: student.nim,
        studyProgramName: student.studyProgramName,
        gpa: 2.40,
        attendanceAverage: 68.0,
        selfEfficacyScore: 2.20,
        resultStatus: InferenceStatus.complete,
        initialFacts: const ['IPK_PERLU_PERHATIAN'],
        derivedFacts: const ['INDIKASI_EVALUASI_PRIORITAS'],
        firedRuleCodes: const ['R01'],
        recommendationTitles: const ['Evaluasi Kinerja & Rencana Studi'],
        kbVersion: 'v1.0',
        analyzedAt: DateTime(2026, 12, 11, 10, 0),
      );

      final bytes = await pdfService.buildMentoringHistoryReportPdf(
        student: student,
        analyses: [analysis],
        consultations: const [],
        createdByName: 'Dosen PA',
      );
      expectValidPdf(bytes);
    });

    test(
        '5 & 6. builds History Report with multiple records & long multi-page text',
        () async {
      final student = makeCandidate();
      final longParagraph = List.filled(
        40,
        'Catatan diskusi mendalam mengenai strategi belajar mata kuliah paket semester berjalan dan koordinasi kehadiran perkuliahan.',
      ).join(' ');

      final analyses = List.generate(
        5,
        (i) => AnalysisHistoryItem(
          id: 'snap-$i',
          respondentId: student.respondentId,
          respondentCode: student.respondentCode,
          fullName: student.fullName,
          nim: student.nim,
          studyProgramName: student.studyProgramName,
          gpa: 2.40 + (i * 0.1),
          attendanceAverage: 68.0 + i,
          selfEfficacyScore: 2.20,
          resultStatus: InferenceStatus.complete,
          initialFacts: const ['IPK_PERLU_PERHATIAN'],
          derivedFacts: const ['INDIKASI_EVALUASI_PRIORITAS'],
          firedRuleCodes: const ['R01', 'R11'],
          recommendationTitles: const ['Evaluasi Kinerja & Rencana Studi'],
          kbVersion: i.isEven ? 'v1.0' : 'v2.0-guided',
          analyzedAt: DateTime(2026, 12, 1 + i, 10, 0),
        ),
      );

      final consultations = List.generate(
        4,
        (i) => ConsultationRecord(
          id: 'cons-$i',
          respondentId: student.respondentId,
          studentName: student.fullName,
          nim: student.nim,
          advisorName: 'Dr. Andi Wijaya',
          consultationDate: DateTime(2026, 12, 2 + i, 14, 0),
          notes: 'Sesi ${i + 1}: $longParagraph',
          followUpStatus: ConsultationFollowUpStatus.inProgress,
          agreedActions: 'Evaluasi progres sebelum UTS.',
          nextConsultationDate: DateTime(2026, 12, 20 + i),
        ),
      );

      final bytes = await pdfService.buildMentoringHistoryReportPdf(
        student: student,
        analyses: analyses,
        consultations: consultations,
        createdByName: 'Dr. Andi Wijaya',
      );
      expectValidPdf(bytes);
    });
  });
}
