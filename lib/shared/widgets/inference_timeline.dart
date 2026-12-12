import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../domain/expert_system/default_knowledge_base.dart';
import '../../domain/expert_system/fc_models.dart';

/// Vertical step-by-step Forward Chaining reasoning timeline preserving full
/// technical auditability (initial facts, iterations, derived facts, working memory).
class InferenceTimeline extends StatelessWidget {
  const InferenceTimeline({
    super.key,
    required this.result,
    this.knowledgeBase,
  });

  final ForwardChainingResult result;
  final KnowledgeBase? knowledgeBase;

  String _factLabel(String code) {
    final fact = knowledgeBase?.findFact(code) ??
        DefaultKnowledgeBase.guidedConsultationV2.findFact(code);
    return fact?.name ?? AppFormatters.humanizeCode(code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fakta Awal (Working Memory Awal)',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final code in result.initialFacts)
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  _factLabel(code),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Linimasa Iterasi Aturan IF–THEN',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (result.iterations.isEmpty)
          Text(
            'Tidak ada aturan yang terpenuhi pada siklus inferensi.',
            style: theme.textTheme.bodySmall,
          )
        else
          for (var i = 0; i < result.iterations.length; i++)
            _TimelineStep(
              step: result.iterations[i],
              factLabel: _factLabel,
              isLast: i == result.iterations.length - 1,
            ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Working Memory Akhir (${result.finalWorkingMemory.length} fakta)',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                result.finalWorkingMemory.map(_factLabel).join(' • '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.step,
    required this.factLabel,
    required this.isLast,
  });

  final InferenceIteration step;
  final String Function(String code) factLabel;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    '${step.iterationNumber}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: theme.colorScheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${step.firedRuleCode}: ${step.firedRuleName}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      children: [
                        TextSpan(
                          text: 'IF ',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        for (var i = 0;
                            i < step.matchedConditions.length;
                            i++) ...[
                          if (i > 0)
                            const TextSpan(
                              text: ' AND ',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.secondaryColor,
                              ),
                            ),
                          TextSpan(
                            text: factLabel(step.matchedConditions[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      children: [
                        const TextSpan(
                          text: 'THEN ',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF15803D),
                          ),
                        ),
                        TextSpan(
                          text: step.producedFacts.isEmpty
                              ? '(fakta sudah ada di Working Memory)'
                              : step.producedFacts.map(factLabel).join(', '),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
