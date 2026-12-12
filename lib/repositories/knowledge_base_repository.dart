import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/expert_system/default_knowledge_base.dart';
import '../domain/expert_system/fc_models.dart';
import '../services/supabase_service.dart';

/// Loads the Forward Chaining Knowledge Base from Supabase (`fc_*` tables)
/// when available, and falls back to [DefaultKnowledgeBase.simulationDraft].
class KnowledgeBaseRepository {
  KnowledgeBaseRepository(this._client);

  final SupabaseClient _client;

  Future<KnowledgeBase> loadActiveKnowledgeBase() async {
    try {
      if (_client.auth.currentSession == null) {
        return DefaultKnowledgeBase.simulationDraft;
      }

      final results = await Future.wait([
        _client.from('fc_facts').select().eq('is_active', true),
        _client
            .from('fc_rules')
            .select()
            .eq('is_active', true)
            .order('priority_order'),
        _client.from('fc_rule_conditions').select().order('condition_order'),
        _client.from('fc_rule_conclusions').select(),
        _client
            .from('fc_recommendations')
            .select()
            .eq('is_active', true)
            .order('priority_order'),
      ]);

      final factRows = results[0];
      final ruleRows = results[1];
      final condRows = results[2];
      final conclRows = results[3];
      final recRows = results[4];

      if (factRows.isEmpty || ruleRows.isEmpty || recRows.isEmpty) {
        return DefaultKnowledgeBase.simulationDraft;
      }

      final factCodeById = <String, String>{};
      final facts = <Fact>[];
      for (final row in factRows) {
        final id = row['id'] as String;
        final code = row['fact_code'] as String;
        factCodeById[id] = code;
        facts.add(
          Fact(
            code: code,
            name: row['fact_name'] as String,
            description: row['description'] as String,
            type: FactType.fromDb(row['fact_type'] as String),
            sourceVariable: row['source_variable'] as String?,
            evidenceNote: row['evidence_note'] as String?,
          ),
        );
      }

      final conditionsByRuleId = <String, List<String>>{};
      for (final row in condRows) {
        final ruleId = row['rule_id'] as String;
        final factCode = factCodeById[row['fact_id'] as String];
        if (factCode != null) {
          conditionsByRuleId.putIfAbsent(ruleId, () => []).add(factCode);
        }
      }

      final conclusionsByRuleId = <String, List<String>>{};
      for (final row in conclRows) {
        final ruleId = row['rule_id'] as String;
        final factCode = factCodeById[row['fact_id'] as String];
        if (factCode != null) {
          conclusionsByRuleId.putIfAbsent(ruleId, () => []).add(factCode);
        }
      }

      final rules = <ExpertRule>[];
      var hasDraft = false;
      var kbVersion = DefaultKnowledgeBase.simulationDraft.version;

      for (final row in ruleRows) {
        final id = row['id'] as String;
        final status = row['validation_status'] as String? ?? 'DRAFT';
        if (status != 'VALIDATED') hasDraft = true;
        kbVersion = row['kb_version'] as String? ?? kbVersion;

        rules.add(
          ExpertRule(
            code: row['rule_code'] as String,
            name: row['rule_name'] as String,
            description: row['description'] as String,
            conditions: conditionsByRuleId[id] ?? const [],
            conclusions: conclusionsByRuleId[id] ?? const [],
            priorityOrder: row['priority_order'] as int? ?? 100,
            validationStatus: status,
            isActive: row['is_active'] as bool? ?? true,
          ),
        );
      }

      final recommendations = <Recommendation>[];
      for (final row in recRows) {
        final triggerFactId = row['trigger_fact_id'] as String?;
        final triggerFactCode =
            triggerFactId != null ? factCodeById[triggerFactId] : null;
        if (triggerFactCode == null) continue;

        final rawSteps = row['action_steps'] as List? ?? const [];
        recommendations.add(
          Recommendation(
            code: row['recommendation_code'] as String,
            title: row['title'] as String,
            category: row['category'] as String,
            description: row['description'] as String,
            actionSteps: rawSteps.map((e) => e.toString()).toList(),
            triggerFactCode: triggerFactCode,
            priorityOrder: row['priority_order'] as int? ?? 100,
            isActive: row['is_active'] as bool? ?? true,
          ),
        );
      }

      return KnowledgeBase(
        version: kbVersion,
        isSimulationMode: hasDraft,
        validationNote: hasDraft
            ? 'Sebagian aturan berstatus DRAFT (belum divalidasi penuh oleh Dosen PA / Pakar).'
            : 'Knowledge Base tervalidasi pakar.',
        facts: List.unmodifiable(facts),
        rules: List.unmodifiable(rules),
        recommendations: List.unmodifiable(recommendations),
        source: KnowledgeBaseSource.supabase,
      );
    } catch (_) {
      return DefaultKnowledgeBase.simulationDraft;
    }
  }
}

final knowledgeBaseRepositoryProvider =
    Provider<KnowledgeBaseRepository>((ref) {
  return KnowledgeBaseRepository(ref.watch(supabaseClientProvider));
});

final knowledgeBaseProvider = FutureProvider<KnowledgeBase>((ref) async {
  return ref.read(knowledgeBaseRepositoryProvider).loadActiveKnowledgeBase();
});
