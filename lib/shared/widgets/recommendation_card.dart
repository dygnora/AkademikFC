import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/expert_system/fc_models.dart';
import '../../domain/expert_system/recommendation_presentation.dart';
import 'status_badge.dart';

/// Structured mentoring recommendation card showing what was identified,
/// why the recommendation applies, practical PA steps, and next steps for students.
class RecommendationCard extends StatelessWidget {
  const RecommendationCard({
    super.key,
    required this.resolved,
    required this.priorityRank,
    this.isPrimary = false,
    this.showAdvisorSteps = true,
    this.showRuleTrace = false,
  });

  final ResolvedRecommendation resolved;
  final int priorityRank;
  final bool isPrimary;
  final bool showAdvisorSteps;
  final bool showRuleTrace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rec = resolved.recommendation;
    final guidance = RecommendationPresentationHelper.guidanceFor(resolved);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isPrimary
              ? theme.colorScheme.primary.withValues(alpha: 0.45)
              : theme.dividerColor.withValues(alpha: 0.35),
          width: isPrimary ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: isPrimary
                      ? 'Prioritas #$priorityRank • Utama'
                      : 'Rekomendasi #$priorityRank',
                  color: isPrimary
                      ? theme.colorScheme.primary
                      : AppTheme.secondaryColor,
                ),
                StatusBadge(
                  label: rec.category,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              rec.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              guidance.whyAppears,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (showAdvisorSteps && guidance.advisorSteps.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Langkah Tindak Lanjut Dosen PA:',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              for (final step in guidance.advisorSteps)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(step, style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
            ],
            if (guidance.studentSteps.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                showAdvisorSteps
                    ? 'Langkah yang Dapat Dilakukan Mahasiswa:'
                    : 'Langkah Selanjutnya untuk Anda:',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              for (final step in guidance.studentSteps)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.arrow_right_alt_rounded,
                        size: 18,
                        color: AppTheme.secondaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(step, style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
            ],
            if (showRuleTrace && resolved.triggeredByRuleCodes.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                'Referensi aturan pemicu: ${resolved.triggeredByRuleCodes.join(", ")}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
