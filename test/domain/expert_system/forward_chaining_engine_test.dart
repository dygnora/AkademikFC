import 'package:akademikfc/domain/expert_system/default_knowledge_base.dart';
import 'package:akademikfc/domain/expert_system/fact_threshold_config.dart';
import 'package:akademikfc/domain/expert_system/fc_models.dart';
import 'package:akademikfc/domain/expert_system/forward_chaining_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = ForwardChainingEngine();

  group('FactExtractor', () {
    const extractor = FactExtractor();

    test('extracts expected facts across boundary values', () {
      expect(
        extractor.extractInitialFacts(
          const AcademicInput(gpa: 2.74, attendance: 74.9, selfEfficacy: 2.49),
        ),
        equals([
          'IPK_PERLU_PERHATIAN',
          'KEHADIRAN_DI_BAWAH_STANDAR',
          'SE_RENDAH',
        ]),
      );

      expect(
        extractor.extractInitialFacts(
          const AcademicInput(gpa: 2.75, attendance: 75.0, selfEfficacy: 2.50),
        ),
        equals([
          'IPK_CUKUP',
          'KEHADIRAN_MEMENUHI_STANDAR',
          'SE_SEDANG',
        ]),
      );

      expect(
        extractor.extractInitialFacts(
          const AcademicInput(gpa: 3.51, attendance: 92.0, selfEfficacy: 3.25),
        ),
        equals([
          'IPK_TINGGI',
          'KEHADIRAN_MEMENUHI_STANDAR',
          'SE_TINGGI',
        ]),
      );
    });

    test('throws ArgumentError on out-of-bounds input', () {
      expect(
        () => extractor.extractInitialFacts(
          const AcademicInput(gpa: 4.5, attendance: 80, selfEfficacy: 3.0),
        ),
        throwsArgumentError,
      );
    });
  });

  group('ForwardChainingEngine', () {
    test('multi-step chaining produces integrated consultation without duplicates',
        () {
      final result = engine.evaluateInput(
        const AcademicInput(gpa: 2.30, attendance: 65.0, selfEfficacy: 2.10),
      );

      expect(result.status, InferenceStatus.complete);
      expect(
        result.derivedFacts,
        containsAll([
          'INDIKASI_EVALUASI_PRIORITAS',
          'INDIKASI_DUKUNGAN_SELF_EFFICACY',
          'GOAL_KONSULTASI_TERPADU',
          'GOAL_EVALUASI_AKADEMIK',
          'GOAL_PEMANTAUAN_KEHADIRAN',
          'GOAL_DUKUNGAN_SELF_EFFICACY',
        ]),
      );

      final recCodes =
          result.recommendations.map((r) => r.recommendation.code).toList();
      expect(recCodes.toSet().length, recCodes.length);
      expect(
        recCodes,
        equals([
          'REC_KONSULTASI_TERPADU',
          'REC_EVALUASI_AKADEMIK',
          'REC_PEMANTAUAN_KEHADIRAN',
          'REC_DUKUNGAN_SELF_EFFICACY',
        ]),
      );
      expect(result.iterations.length, greaterThanOrEqualTo(4));
    });

    test('high GPA + good attendance + high SE recommends enrichment', () {
      final result = engine.evaluateInput(
        const AcademicInput(gpa: 3.75, attendance: 95.0, selfEfficacy: 3.60),
      );

      expect(result.status, InferenceStatus.complete);
      expect(
        result.recommendations.map((r) => r.recommendation.code),
        equals(['REC_PEMELIHARAAN_PRESTASI']),
      );
    });

    test('prevents infinite loops on cyclic rules via refractoriness', () {
      const cyclicKb = KnowledgeBase(
        version: 'test-cyclic',
        isSimulationMode: true,
        validationNote: 'test',
        facts: [],
        rules: [
          ExpertRule(
            code: 'C1',
            name: 'A to B',
            description: 'A -> B',
            conditions: ['A'],
            conclusions: ['B'],
            priorityOrder: 1,
          ),
          ExpertRule(
            code: 'C2',
            name: 'B to A',
            description: 'B -> A',
            conditions: ['B'],
            conclusions: ['A'],
            priorityOrder: 2,
          ),
        ],
        recommendations: [],
      );

      final result = engine.evaluateFacts(['A'], knowledgeBase: cyclicKb);
      expect(result.status, InferenceStatus.noMatchingRule);
      expect(result.firedRuleCodes, equals(['C1', 'C2']));
    });

    test('returns noMatchingRule when no rule conditions match', () {
      final result = engine.evaluateFacts(
        ['UNKNOWN_FACT'],
        knowledgeBase: DefaultKnowledgeBase.simulationDraft,
      );

      expect(result.status, InferenceStatus.noMatchingRule);
      expect(result.iterations, isEmpty);
      expect(result.recommendations, isEmpty);
    });

    test('returns inferenceError on invalid numeric input', () {
      final result = engine.evaluateInput(
        const AcademicInput(gpa: -1.0, attendance: 80.0, selfEfficacy: 3.0),
      );

      expect(result.status, InferenceStatus.inferenceError);
      expect(result.errorMessage, isNotNull);
    });
  });
}
