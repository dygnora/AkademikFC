// Pure Dart domain models for the AkademikFC Forward Chaining Expert System.

enum FactType {
  initial('INITIAL', 'Fakta Awal'),
  derived('DERIVED', 'Fakta Turunan'),
  goal('GOAL', 'Fakta Tujuan');

  const FactType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static FactType fromDb(String value) {
    return FactType.values.firstWhere(
      (e) => e.dbValue == value.toUpperCase(),
      orElse: () => FactType.initial,
    );
  }
}

enum InferenceStatus {
  complete('complete', 'Rekomendasi Tersedia'),
  incompleteData('incomplete_data', 'Data Belum Lengkap'),
  noMatchingRule('no_matching_rule', 'Tidak Ada Aturan Cocok'),
  inferenceError('inference_error', 'Kesalahan Inferensi');

  const InferenceStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static InferenceStatus fromDb(String value) {
    return InferenceStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => InferenceStatus.inferenceError,
    );
  }
}

class Fact {
  const Fact({
    required this.code,
    required this.name,
    required this.description,
    required this.type,
    this.sourceVariable,
    this.evidenceNote,
  });

  final String code;
  final String name;
  final String description;
  final FactType type;
  final String? sourceVariable;
  final String? evidenceNote;
}

class ExpertRule {
  const ExpertRule({
    required this.code,
    required this.name,
    required this.description,
    required this.conditions,
    required this.conclusions,
    this.priorityOrder = 100,
    this.validationStatus = 'DRAFT',
    this.isActive = true,
  });

  final String code;
  final String name;
  final String description;
  final List<String> conditions;
  final List<String> conclusions;
  final int priorityOrder;
  final String validationStatus;
  final bool isActive;
}

class Recommendation {
  const Recommendation({
    required this.code,
    required this.title,
    required this.category,
    required this.description,
    required this.actionSteps,
    required this.triggerFactCode,
    this.priorityOrder = 100,
    this.isActive = true,
  });

  final String code;
  final String title;
  final String category;
  final String description;
  final List<String> actionSteps;
  final String triggerFactCode;
  final int priorityOrder;
  final bool isActive;
}

class ResolvedRecommendation {
  const ResolvedRecommendation({
    required this.recommendation,
    required this.triggeredByRuleCodes,
    required this.supportingFactCodes,
  });

  final Recommendation recommendation;
  final List<String> triggeredByRuleCodes;
  final List<String> supportingFactCodes;
}

class InferenceIteration {
  const InferenceIteration({
    required this.iterationNumber,
    required this.firedRuleCode,
    required this.firedRuleName,
    required this.matchedConditions,
    required this.producedFacts,
    required this.workingMemorySnapshot,
  });

  final int iterationNumber;
  final String firedRuleCode;
  final String firedRuleName;
  final List<String> matchedConditions;
  final List<String> producedFacts;
  final List<String> workingMemorySnapshot;
}

class AcademicInput {
  const AcademicInput({
    required this.gpa,
    required this.attendance,
    required this.selfEfficacy,
  });

  final double gpa;
  final double attendance;
  final double selfEfficacy;
}

enum KnowledgeBaseSource {
  localFallback('local_fallback', 'Fallback Lokal (DefaultKnowledgeBase)'),
  supabase('supabase', 'Database Supabase');

  const KnowledgeBaseSource(this.dbValue, this.label);
  final String dbValue;
  final String label;
}

class KnowledgeBase {
  const KnowledgeBase({
    required this.version,
    required this.isSimulationMode,
    required this.validationNote,
    required this.facts,
    required this.rules,
    required this.recommendations,
    this.source = KnowledgeBaseSource.localFallback,
  });

  final String version;
  final bool isSimulationMode;
  final String validationNote;
  final List<Fact> facts;
  final List<ExpertRule> rules;
  final List<Recommendation> recommendations;
  final KnowledgeBaseSource source;

  Fact? findFact(String code) {
    for (final fact in facts) {
      if (fact.code == code) return fact;
    }
    return null;
  }
}

class ForwardChainingResult {
  const ForwardChainingResult({
    required this.status,
    required this.kbVersion,
    required this.initialFacts,
    required this.derivedFacts,
    required this.finalWorkingMemory,
    required this.iterations,
    required this.recommendations,
    this.errorMessage,
  });

  final InferenceStatus status;
  final String kbVersion;
  final List<String> initialFacts;
  final List<String> derivedFacts;
  final List<String> finalWorkingMemory;
  final List<InferenceIteration> iterations;
  final List<ResolvedRecommendation> recommendations;
  final String? errorMessage;

  List<String> get firedRuleCodes =>
      iterations.map((e) => e.firedRuleCode).toList(growable: false);
}
