/// Follow-up consultation record logged by an academic advisor (Dosen PA).
/// Kept distinct from automated [AnalysisHistoryItem].
enum ConsultationFollowUpStatus {
  scheduled('SCHEDULED', 'Terjadwal'),
  inProgress('IN_PROGRESS', 'Berjalan'),
  completed('COMPLETED', 'Selesai');

  const ConsultationFollowUpStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ConsultationFollowUpStatus fromDb(String value) {
    return ConsultationFollowUpStatus.values.firstWhere(
      (e) => e.dbValue == value.toUpperCase(),
      orElse: () => ConsultationFollowUpStatus.scheduled,
    );
  }
}

class ConsultationRecord {
  const ConsultationRecord({
    required this.id,
    this.analysisId,
    required this.respondentId,
    required this.studentName,
    required this.nim,
    required this.advisorName,
    required this.consultationDate,
    required this.notes,
    required this.followUpStatus,
    this.agreedActions = '',
    this.nextConsultationDate,
  });

  final String id;
  final String? analysisId;
  final String respondentId;
  final String studentName;
  final String nim;
  final String advisorName;
  final DateTime consultationDate;
  final String notes;
  final ConsultationFollowUpStatus followUpStatus;
  final String agreedActions;
  final DateTime? nextConsultationDate;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'analysis_id': analysisId,
      'respondent_id': respondentId,
      'student_name': studentName,
      'nim': nim,
      'advisor_name': advisorName,
      'consultation_date': consultationDate.toIso8601String(),
      'notes': notes,
      'follow_up_status': followUpStatus.dbValue,
      'agreed_actions': agreedActions,
      'next_consultation_date': nextConsultationDate?.toIso8601String(),
    };
  }

  factory ConsultationRecord.fromJson(Map<String, dynamic> json) {
    final nextDateRaw = json['next_consultation_date'] as String?;
    return ConsultationRecord(
      id: json['id'] as String,
      analysisId: json['analysis_id'] as String?,
      respondentId: json['respondent_id'] as String,
      studentName: json['student_name'] as String? ?? '-',
      nim: json['nim'] as String? ?? '-',
      advisorName: json['advisor_name'] as String? ?? 'Dosen PA',
      consultationDate: DateTime.parse(json['consultation_date'] as String),
      notes: json['notes'] as String? ?? '',
      followUpStatus: ConsultationFollowUpStatus.fromDb(
        json['follow_up_status'] as String? ?? 'SCHEDULED',
      ),
      agreedActions: json['agreed_actions'] as String? ?? '',
      nextConsultationDate:
          nextDateRaw != null ? DateTime.tryParse(nextDateRaw) : null,
    );
  }
}
