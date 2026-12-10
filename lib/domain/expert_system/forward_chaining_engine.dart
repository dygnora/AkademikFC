import 'default_knowledge_base.dart';
import 'fact_threshold_config.dart';
import 'fc_models.dart';

/// Pure Dart data-driven Forward Chaining inference engine.
///
/// Starts from [initialFacts] in Working Memory, iteratively fires active rules
/// whose `AND` conditions are satisfied (skipping already-fired rules to
/// prevent infinite loops), until no new rules can fire (fixed point).
class ForwardChainingEngine {
  const ForwardChainingEngine({
    this.maxIterations = 100,
  });

  final int maxIterations;

  /// Evaluates numerical [AcademicInput] end-to-end: extracts initial facts,
  /// runs Forward Chaining, and resolves deduplicated recommendations.
  ForwardChainingResult evaluateInput(
    AcademicInput input, {
    KnowledgeBase? knowledgeBase,
    FactThresholdConfig? thresholds,
  }) {
    final kb = knowledgeBase ?? DefaultKnowledgeBase.simulationDraft;
    try {
      final extractor = FactExtractor(
        thresholds: thresholds ?? FactThresholdConfig.simulationDraft,
      );
      final initialFacts = extractor.extractInitialFacts(input);
      return evaluateFacts(initialFacts, knowledgeBase: kb);
    } catch (e) {
      return ForwardChainingResult(
        status: InferenceStatus.inferenceError,
        kbVersion: kb.version,
        initialFacts: const [],
        derivedFacts: const [],
        finalWorkingMemory: const [],
        iterations: const [],
        recommendations: const [],
        errorMessage: e.toString(),
      );
    }
  }

  /// Runs Forward Chaining directly from a list of initial fact codes.
  ForwardChainingResult evaluateFacts(
    List<String> initialFacts, {
    KnowledgeBase? knowledgeBase,
  }) {
    final kb = knowledgeBase ?? DefaultKnowledgeBase.simulationDraft;
    try {
      final workingMemory = <String>{};
      final orderedWorkingMemory = <String>[];
      for (final fact in initialFacts) {
        if (workingMemory.add(fact)) {
          orderedWorkingMemory.add(fact);
        }
      }

      final sortedRules = kb.rules
          .where((r) => r.isActive && r.conditions.isNotEmpty)
          .toList()
        ..sort((a, b) => a.priorityOrder.compareTo(b.priorityOrder));

      final firedRuleCodes = <String>{};
      final derivedFacts = <String>[];
      final iterations = <InferenceIteration>[];
      final ruleByConclusionFact = <String, List<String>>{};

      var iterationCount = 0;
      var changed = true;

      while (changed && iterationCount < maxIterations) {
        changed = false;
        for (final rule in sortedRules) {
          if (firedRuleCodes.contains(rule.code)) continue;

          final allSatisfied = rule.conditions.every(workingMemory.contains);
          if (!allSatisfied) continue;

          firedRuleCodes.add(rule.code);
          iterationCount++;

          final newlyProduced = <String>[];
          for (final conclusion in rule.conclusions) {
            ruleByConclusionFact
                .putIfAbsent(conclusion, () => [])
                .add(rule.code);
            if (workingMemory.add(conclusion)) {
              orderedWorkingMemory.add(conclusion);
              derivedFacts.add(conclusion);
              newlyProduced.add(conclusion);
            }
          }

          iterations.add(
            InferenceIteration(
              iterationNumber: iterationCount,
              firedRuleCode: rule.code,
              firedRuleName: rule.name,
              matchedConditions: List.unmodifiable(rule.conditions),
              producedFacts: List.unmodifiable(newlyProduced),
              workingMemorySnapshot: List.unmodifiable(orderedWorkingMemory),
            ),
          );

          // Restart scan from highest-priority rule when working memory grows.
          changed = true;
          break;
        }
      }

      final resolved = _resolveRecommendations(
        kb: kb,
        workingMemory: workingMemory,
        ruleByConclusionFact: ruleByConclusionFact,
      );

      final status = resolved.isEmpty
          ? InferenceStatus.noMatchingRule
          : InferenceStatus.complete;

      return ForwardChainingResult(
        status: status,
        kbVersion: kb.version,
        initialFacts: List.unmodifiable(initialFacts),
        derivedFacts: List.unmodifiable(derivedFacts),
        finalWorkingMemory: List.unmodifiable(orderedWorkingMemory),
        iterations: List.unmodifiable(iterations),
        recommendations: resolved,
      );
    } catch (e) {
      return ForwardChainingResult(
        status: InferenceStatus.inferenceError,
        kbVersion: kb.version,
        initialFacts: List.unmodifiable(initialFacts),
        derivedFacts: const [],
        finalWorkingMemory: List.unmodifiable(initialFacts),
        iterations: const [],
        recommendations: const [],
        errorMessage: e.toString(),
      );
    }
  }

  List<ResolvedRecommendation> _resolveRecommendations({
    required KnowledgeBase kb,
    required Set<String> workingMemory,
    required Map<String, List<String>> ruleByConclusionFact,
  }) {
    final activeRecs = kb.recommendations
        .where((r) => r.isActive && workingMemory.contains(r.triggerFactCode))
        .toList()
      ..sort((a, b) => a.priorityOrder.compareTo(b.priorityOrder));

    final seenCodes = <String>{};
    final resolved = <ResolvedRecommendation>[];

    for (final rec in activeRecs) {
      if (!seenCodes.add(rec.code)) continue;
      final triggeredBy =
          ruleByConclusionFact[rec.triggerFactCode] ?? const <String>[];
      resolved.add(
        ResolvedRecommendation(
          recommendation: rec,
          triggeredByRuleCodes: List.unmodifiable(triggeredBy),
          supportingFactCodes: List.unmodifiable([rec.triggerFactCode]),
        ),
      );
    }

    return List.unmodifiable(resolved);
  }
}
