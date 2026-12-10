import '../core/constants/app_constants.dart';
import '../domain/expert_system/fc_models.dart';

/// Aggregated student record from AkademikQ combined with Forward Chaining
/// eligibility validation and expert system inference output.
class RespondentFcCandidate {
  const RespondentFcCandidate({
    required this.respondentId,
    required this.respondentCode,
    required this.fullName,
    required this.nim,
    required this.classType,
    required this.cohortYear,
    required this.studyProgramId,
    required this.studyProgramName,
    required this.concentrationId,
    required this.concentrationName,
    required this.assessmentSubmissionId,
    required this.instrumentId,
    required this.gpa,
    required this.assessmentStatus,
    required this.completedSemesters,
    required this.attendanceAverage,
    required this.attendanceCompletionStatus,
    required this.selfEfficacyScore,
    required this.dimensionScores,
    required this.answeredQuestionsCount,
    required this.totalActiveQuestionsCount,
    required this.eligibilityIssues,
    required this.fcResult,
  });

  final String respondentId;
  final String respondentCode;
  final String fullName;
  final String nim;
  final ClassType classType;
  final int cohortYear;
  final String studyProgramId;
  final String studyProgramName;
  final String concentrationId;
  final String concentrationName;
  final String? assessmentSubmissionId;
  final String? instrumentId;

  final double? gpa;
  final AssessmentStatus? assessmentStatus;
  final int completedSemesters;
  final double? attendanceAverage;
  final AttendanceStatus attendanceCompletionStatus;
  final double? selfEfficacyScore;
  final Map<String, double> dimensionScores;
  final int answeredQuestionsCount;
  final int totalActiveQuestionsCount;

  final List<String> eligibilityIssues;
  final ForwardChainingResult? fcResult;

  bool get isEligible => eligibilityIssues.isEmpty;

  InferenceStatus get effectiveStatus {
    if (!isEligible) return InferenceStatus.incompleteData;
    return fcResult?.status ?? InferenceStatus.inferenceError;
  }

  String get primaryRecommendationTitle {
    if (!isEligible) return 'Belum Dapat Diproses';
    final recs = fcResult?.recommendations ?? const [];
    if (recs.isEmpty) {
      return effectiveStatus.label;
    }
    return recs.first.recommendation.title;
  }
}
