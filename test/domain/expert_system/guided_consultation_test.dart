import 'package:akademikfc/domain/expert_system/consultation_questions.dart';
import 'package:akademikfc/domain/expert_system/default_knowledge_base.dart';
import 'package:akademikfc/domain/expert_system/fact_threshold_config.dart';
import 'package:akademikfc/domain/expert_system/fc_models.dart';
import 'package:akademikfc/domain/expert_system/forward_chaining_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = ForwardChainingEngine();
  const extractor = FactExtractor();

  group('Guided Expert Consultation (Approach B)', () {
    test('skipped or unanswered questions emit NO facts', () {
      final facts = ConsultationQuestionCatalog.extractFacts({
        'Q1': 'Q1_SKIP',
        'Q2': null,
        'Q3': 'Q3_SKIP',
      });
      expect(facts, isEmpty);
    });

    test('answers combine with AkademikQ facts and trigger R17-R20 without altering R01-R16',
        () {
      final academicFacts = extractor.extractInitialFacts(
        const AcademicInput(gpa: 2.35, attendance: 70.0, selfEfficacy: 2.20),
      );
      final consultationFacts = ConsultationQuestionCatalog.extractFacts({
        'Q1': 'Q1_YA',
        'Q2': 'Q2_BELUM',
        'Q3': 'Q3_YA',
        'Q4': 'Q4_BERSEDIA',
      });

      final result = engine.evaluateFacts(
        [...academicFacts, ...consultationFacts],
        knowledgeBase: DefaultKnowledgeBase.guidedConsultationV2,
      );

      expect(result.status, InferenceStatus.complete);
      expect(result.kbVersion, 'v2.0-guided');
      expect(
        result.firedRuleCodes,
        containsAll(['R01', 'R05', 'R10', 'R17', 'R18', 'R19', 'R20']),
      );
      expect(
        result.recommendations.map((r) => r.recommendation.code),
        containsAll([
          'REC_KONSULTASI_TERPADU',
          'REC_PENYESUAIAN_BEBAN_SKS',
          'REC_PENYUSUNAN_RENCANA_STUDI',
          'REC_KOORDINASI_KENDALA_KEHADIRAN',
          'REC_PENDAMPINGAN_TERJADWAL',
        ]),
      );
    });

    test('high-performing student interested in enrichment triggers R21', () {
      final academicFacts = extractor.extractInitialFacts(
        const AcademicInput(gpa: 3.75, attendance: 92.0, selfEfficacy: 3.60),
      );
      final consultationFacts = ConsultationQuestionCatalog.extractFacts({
        'Q5': 'Q5_MINAT',
      });

      final result = engine.evaluateFacts(
        [...academicFacts, ...consultationFacts],
        knowledgeBase: DefaultKnowledgeBase.guidedConsultationV2,
      );

      expect(result.status, InferenceStatus.complete);
      expect(result.firedRuleCodes, containsAll(['R06', 'R15', 'R21']));
      expect(
        result.recommendations.map((r) => r.recommendation.code),
        containsAll(['REC_PEMELIHARAAN_PRESTASI', 'REC_PENGAYAAN_AKADEMIK']),
      );
    });

    test('conflicting enrichment interest on low GPA does NOT trigger R21', () {
      final academicFacts = extractor.extractInitialFacts(
        const AcademicInput(gpa: 2.20, attendance: 85.0, selfEfficacy: 3.00),
      );
      final consultationFacts = ConsultationQuestionCatalog.extractFacts({
        'Q5': 'Q5_MINAT',
      });

      final result = engine.evaluateFacts(
        [...academicFacts, ...consultationFacts],
        knowledgeBase: DefaultKnowledgeBase.guidedConsultationV2,
      );

      expect(
        result.recommendations.map((r) => r.recommendation.code),
        isNot(contains('REC_PENGAYAAN_AKADEMIK')),
      );
    });
  });
}
