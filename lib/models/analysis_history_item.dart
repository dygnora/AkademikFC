import '../domain/expert_system/fc_models.dart';

class SavedRecommendationSnapshot {
  const SavedRecommendationSnapshot({
    required this.code,
    required this.title,
    required this.category,
    required this.whyAppears,
    required this.advisorSteps,
    required this.studentSteps,
    required this.triggeredByRuleCodes,
  });

  final String code;
  final String title;
  final String category;
  final String whyAppears;
  final List<String> advisorSteps;
  final List<String> studentSteps;
  final List<String> triggeredByRuleCodes;

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'title': title,
      'category': category,
      'why_appears': whyAppears,
      'advisor_steps': advisorSteps,
      'student_steps': studentSteps,
      'triggered_by_rule_codes': triggeredByRuleCodes,
    };
  }

  factory SavedRecommendationSnapshot.fromJson(Map<String, dynamic> json) {
    return SavedRecommendationSnapshot(
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '-',
      category: json['category'] as String? ?? '-',
      whyAppears: json['why_appears'] as String? ?? '',
      advisorSteps:
          List<String>.from(json['advisor_steps'] as List? ?? const []),
      studentSteps:
          List<String>.from(json['student_steps'] as List? ?? const []),
      triggeredByRuleCodes: List<String>.from(
        json['triggered_by_rule_codes'] as List? ?? const [],
      ),
    );
  }
}

class SavedIterationSnapshot {
  const SavedIterationSnapshot({
    required this.iterationNumber,
    required this.firedRuleCode,
    required this.firedRuleName,
    required this.matchedConditions,
    required this.producedFacts,
  });

  final int iterationNumber;
  final String firedRuleCode;
  final String firedRuleName;
  final List<String> matchedConditions;
  final List<String> producedFacts;

  Map<String, dynamic> toJson() {
    return {
      'iteration_number': iterationNumber,
      'fired_rule_code': firedRuleCode,
      'fired_rule_name': firedRuleName,
      'matched_conditions': matchedConditions,
      'produced_facts': producedFacts,
    };
  }

  factory SavedIterationSnapshot.fromJson(Map<String, dynamic> json) {
    return SavedIterationSnapshot(
      iterationNumber: json['iteration_number'] as int? ?? 0,
      firedRuleCode: json['fired_rule_code'] as String? ?? '',
      firedRuleName: json['fired_rule_name'] as String? ?? '',
      matchedConditions:
          List<String>.from(json['matched_conditions'] as List? ?? const []),
      producedFacts:
          List<String>.from(json['produced_facts'] as List? ?? const []),
    );
  }
}

/// Persisted snapshot of an automated Forward Chaining analysis (`fc_analysis_history`).
class AnalysisHistoryItem {
  const AnalysisHistoryItem({
    required this.id,
    required this.respondentId,
    required this.respondentCode,
    required this.fullName,
    required this.nim,
    required this.studyProgramName,
    required this.gpa,
    required this.attendanceAverage,
    required this.selfEfficacyScore,
    required this.resultStatus,
    required this.initialFacts,
    required this.derivedFacts,
    required this.firedRuleCodes,
    required this.recommendationTitles,
    required this.kbVersion,
    required this.analyzedAt,
    this.concentrationName,
    this.cohortYear,
    this.classType,
    this.conditionSummary,
    this.recommendationDetails = const [],
    this.iterationsSnapshot = const [],
  });

  final String id;
  final String respondentId;
  final String respondentCode;
  final String fullName;
  final String nim;
  final String studyProgramName;
  final double gpa;
  final double attendanceAverage;
  final double selfEfficacyScore;
  final InferenceStatus resultStatus;
  final List<String> initialFacts;
  final List<String> derivedFacts;
  final List<String> firedRuleCodes;
  final List<String> recommendationTitles;
  final String kbVersion;
  final DateTime analyzedAt;

  // Extended snapshot metadata (nullable/empty for backward compatibility)
  final String? concentrationName;
  final int? cohortYear;
  final String? classType;
  final String? conditionSummary;
  final List<SavedRecommendationSnapshot> recommendationDetails;
  final List<SavedIterationSnapshot> iterationsSnapshot;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'respondent_id': respondentId,
      'respondent_code': respondentCode,
      'full_name': fullName,
      'nim': nim,
      'study_program_name': studyProgramName,
      'gpa': gpa,
      'attendance_average': attendanceAverage,
      'self_efficacy_score': selfEfficacyScore,
      'result_status': resultStatus.dbValue,
      'initial_facts': initialFacts,
      'derived_facts': derivedFacts,
      'fired_rules': firedRuleCodes,
      'recommendation_titles': recommendationTitles,
      'kb_version': kbVersion,
      'analyzed_at': analyzedAt.toIso8601String(),
      'concentration_name': concentrationName,
      'cohort_year': cohortYear,
      'class_type': classType,
      'condition_summary': conditionSummary,
      'recommendation_details':
          recommendationDetails.map((e) => e.toJson()).toList(),
      'iterations_snapshot':
          iterationsSnapshot.map((e) => e.toJson()).toList(),
    };
  }

  factory AnalysisHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawRecDetails =
        json['recommendation_details'] as List<dynamic>? ?? const [];
    final rawIterations =
        json['iterations_snapshot'] as List<dynamic>? ?? const [];
    return AnalysisHistoryItem(
      id: json['id'] as String,
      respondentId: json['respondent_id'] as String,
      respondentCode: json['respondent_code'] as String? ?? '-',
      fullName: json['full_name'] as String? ?? '-',
      nim: json['nim'] as String? ?? '-',
      studyProgramName: json['study_program_name'] as String? ?? '-',
      gpa: (json['gpa'] as num?)?.toDouble() ?? 0.0,
      attendanceAverage: (json['attendance_average'] as num?)?.toDouble() ?? 0.0,
      selfEfficacyScore:
          (json['self_efficacy_score'] as num?)?.toDouble() ?? 0.0,
      resultStatus: InferenceStatus.fromDb(
        json['result_status'] as String? ?? 'inference_error',
      ),
      initialFacts: List<String>.from(json['initial_facts'] as List? ?? []),
      derivedFacts: List<String>.from(json['derived_facts'] as List? ?? []),
      firedRuleCodes: List<String>.from(json['fired_rules'] as List? ?? []),
      recommendationTitles:
          List<String>.from(json['recommendation_titles'] as List? ?? []),
      kbVersion: json['kb_version'] as String? ?? 'v1.0-sim',
      analyzedAt: DateTime.parse(json['analyzed_at'] as String),
      concentrationName: json['concentration_name'] as String?,
      cohortYear: json['cohort_year'] as int?,
      classType: json['class_type'] as String?,
      conditionSummary: json['condition_summary'] as String?,
      recommendationDetails: rawRecDetails
          .map(
            (e) => SavedRecommendationSnapshot.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(),
      iterationsSnapshot: rawIterations
          .map(
            (e) => SavedIterationSnapshot.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }
}
