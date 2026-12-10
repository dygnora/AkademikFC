import '../domain/expert_system/fc_models.dart';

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
    };
  }

  factory AnalysisHistoryItem.fromJson(Map<String, dynamic> json) {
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
    );
  }
}
