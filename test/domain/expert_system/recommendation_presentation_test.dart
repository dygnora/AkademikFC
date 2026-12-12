import 'package:akademikfc/domain/expert_system/fc_models.dart';
import 'package:akademikfc/domain/expert_system/forward_chaining_engine.dart';
import 'package:akademikfc/domain/expert_system/recommendation_presentation.dart';
import 'package:akademikfc/models/consultation_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RecommendationPresentationHelper produces natural Indonesian guidance',
      () {
    const engine = ForwardChainingEngine();
    final result = engine.evaluateInput(
      const AcademicInput(gpa: 2.4, attendance: 70, selfEfficacy: 2.2),
    );

    final summary =
        RecommendationPresentationHelper.buildConditionSummary(result);
    expect(summary, contains('IPK'));
    expect(summary, isNot(contains('IPK_PERLU_PERHATIAN')));

    final bullets =
        RecommendationPresentationHelper.buildPlainConditionBullets(result);
    expect(bullets.length, 3);

    final guidance =
        RecommendationPresentationHelper.guidanceFor(result.recommendations.first);
    expect(guidance.whyAppears, isNotEmpty);
    expect(guidance.advisorSteps, isNotEmpty);
    expect(guidance.studentSteps, isNotEmpty);
  });

  test('ConsultationRecord supports agreedActions and nextConsultationDate', () {
    final now = DateTime(2026, 12, 12, 10, 0);
    final next = DateTime(2026, 12, 26, 10, 0);
    final record = ConsultationRecord(
      id: 'c1',
      respondentId: 'r1',
      studentName: 'Budi',
      nim: '123456',
      advisorName: 'Dr. Andi',
      consultationDate: now,
      notes: 'Diskusi mata kuliah sulit',
      followUpStatus: ConsultationFollowUpStatus.inProgress,
      agreedActions: 'Mengikuti asistensi mata kuliah prioritas',
      nextConsultationDate: next,
    );

    final restored = ConsultationRecord.fromJson(record.toJson());
    expect(
      restored.agreedActions,
      'Mengikuti asistensi mata kuliah prioritas',
    );
    expect(restored.nextConsultationDate, next);
    expect(restored.followUpStatus, ConsultationFollowUpStatus.inProgress);
  });
}
