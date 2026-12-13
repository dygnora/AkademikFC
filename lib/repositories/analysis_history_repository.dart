import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/expert_system/recommendation_presentation.dart';
import '../models/analysis_history_item.dart';
import '../models/consultation_record.dart';
import '../models/respondent_fc_candidate.dart';
import '../services/supabase_service.dart';

const _kAnalysisHistoryKey = 'akademikfc_analysis_history_v1';
const _kConsultationRecordsKey = 'akademikfc_consultation_records_v1';

/// Persists automated [AnalysisHistoryItem] and advisor [ConsultationRecord]
/// locally in SharedPreferences, with best-effort sync to Supabase `fc_*` tables.
class AnalysisHistoryRepository {
  AnalysisHistoryRepository(this._client);

  final SupabaseClient _client;

  Future<List<AnalysisHistoryItem>> fetchAnalyses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAnalysisHistoryKey);
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .map((e) => AnalysisHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.analyzedAt.compareTo(a.analyzedAt));
    return items;
  }

  Future<AnalysisHistoryItem> saveAnalysis(
    RespondentFcCandidate candidate,
  ) async {
    final fc = candidate.fcResult;
    final recDetails = fc == null
        ? const <SavedRecommendationSnapshot>[]
        : fc.recommendations.map((resolved) {
            final guidance =
                RecommendationPresentationHelper.guidanceFor(resolved);
            return SavedRecommendationSnapshot(
              code: resolved.recommendation.code,
              title: resolved.recommendation.title,
              category: resolved.recommendation.category,
              whyAppears: guidance.whyAppears,
              advisorSteps: guidance.advisorSteps,
              studentSteps: guidance.studentSteps,
              triggeredByRuleCodes: resolved.triggeredByRuleCodes,
            );
          }).toList(growable: false);

    final iterSnapshots = fc == null
        ? const <SavedIterationSnapshot>[]
        : fc.iterations
            .map(
              (it) => SavedIterationSnapshot(
                iterationNumber: it.iterationNumber,
                firedRuleCode: it.firedRuleCode,
                firedRuleName: it.firedRuleName,
                matchedConditions: it.matchedConditions,
                producedFacts: it.producedFacts,
              ),
            )
            .toList(growable: false);

    final item = AnalysisHistoryItem(
      id: '${candidate.respondentId}_${DateTime.now().millisecondsSinceEpoch}',
      respondentId: candidate.respondentId,
      respondentCode: candidate.respondentCode,
      fullName: candidate.fullName,
      nim: candidate.nim,
      studyProgramName: candidate.studyProgramName,
      gpa: candidate.gpa ?? 0.0,
      attendanceAverage: candidate.attendanceAverage ?? 0.0,
      selfEfficacyScore: candidate.selfEfficacyScore ?? 0.0,
      resultStatus: candidate.effectiveStatus,
      initialFacts: fc?.initialFacts ?? const [],
      derivedFacts: fc?.derivedFacts ?? const [],
      firedRuleCodes: fc?.firedRuleCodes ?? const [],
      recommendationTitles: fc?.recommendations
              .map((r) => r.recommendation.title)
              .toList(growable: false) ??
          const [],
      kbVersion: fc?.kbVersion ?? 'v1.0',
      analyzedAt: DateTime.now(),
      concentrationName: candidate.concentrationName,
      cohortYear: candidate.cohortYear,
      classType: candidate.classType.dbValue,
      conditionSummary: fc != null
          ? RecommendationPresentationHelper.buildConditionSummary(fc)
          : null,
      recommendationDetails: recDetails,
      iterationsSnapshot: iterSnapshots,
    );

    final current = await fetchAnalyses();
    final updated = [item, ...current].take(100).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAnalysisHistoryKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );

    // Best-effort insert to Supabase when staff is authenticated & table exists.
    final user = _client.auth.currentUser;
    if (user != null) {
      try {
        await _client.from('fc_analysis_history').insert({
          'respondent_id': candidate.respondentId,
          'analyzed_by': user.id,
          'result_status': item.resultStatus.dbValue,
          'input_snapshot': {
            'gpa': item.gpa,
            'attendance_average': item.attendanceAverage,
            'self_efficacy_score': item.selfEfficacyScore,
          },
          'initial_facts': item.initialFacts,
          'derived_facts': item.derivedFacts,
          'fired_rules': item.firedRuleCodes,
          'recommendations_output': item.recommendationTitles,
          'kb_version': item.kbVersion,
        });
      } catch (_) {
        // Local history remains preserved even if remote SQL migration is pending.
      }
    }

    return item;
  }

  Future<List<ConsultationRecord>> fetchConsultations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kConsultationRecordsKey);
    if (raw == null || raw.isEmpty) return const [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .map((e) => ConsultationRecord.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.consultationDate.compareTo(a.consultationDate));
    return items;
  }

  Future<ConsultationRecord> saveConsultation({
    required RespondentFcCandidate candidate,
    required String advisorName,
    required String notes,
    required ConsultationFollowUpStatus followUpStatus,
    DateTime? consultationDate,
    String agreedActions = '',
    DateTime? nextConsultationDate,
    String? analysisId,
  }) async {
    final effectiveDate = consultationDate ?? DateTime.now();
    final trimmedActions = agreedActions.trim();
    final record = ConsultationRecord(
      id: 'cons_${candidate.respondentId}_${DateTime.now().millisecondsSinceEpoch}',
      analysisId: analysisId,
      respondentId: candidate.respondentId,
      studentName: candidate.fullName,
      nim: candidate.nim,
      advisorName: advisorName.trim().isEmpty ? 'Dosen PA' : advisorName.trim(),
      consultationDate: effectiveDate,
      notes: notes.trim(),
      followUpStatus: followUpStatus,
      agreedActions: trimmedActions,
      nextConsultationDate: nextConsultationDate,
    );

    final current = await fetchConsultations();
    final updated = [record, ...current].take(100).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kConsultationRecordsKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );

    final user = _client.auth.currentUser;
    if (user != null) {
      try {
        await _client.from('fc_consultation_records').insert({
          'respondent_id': candidate.respondentId,
          'advisor_id': user.id,
          'consultation_date': record.consultationDate.toIso8601String(),
          'notes': record.notes,
          'follow_up_status': record.followUpStatus.dbValue,
        });
      } catch (_) {
        // Local record remains preserved if remote SQL migration is pending.
      }
    }

    return record;
  }

  Future<void> clearAllLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAnalysisHistoryKey);
    await prefs.remove(_kConsultationRecordsKey);
  }
}

final analysisHistoryRepositoryProvider =
    Provider<AnalysisHistoryRepository>((ref) {
  return AnalysisHistoryRepository(ref.watch(supabaseClientProvider));
});

final analysisHistoryProvider =
    FutureProvider<List<AnalysisHistoryItem>>((ref) async {
  return ref.read(analysisHistoryRepositoryProvider).fetchAnalyses();
});

final consultationRecordsProvider =
    FutureProvider<List<ConsultationRecord>>((ref) async {
  return ref.read(analysisHistoryRepositoryProvider).fetchConsultations();
});
