import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/expert_system/fc_models.dart';
import '../../models/respondent_fc_candidate.dart';
import 'status_badge.dart';

/// Consistent student identity header card used across detail views.
class StudentProfileHeader extends StatelessWidget {
  const StudentProfileHeader({
    super.key,
    required this.candidate,
    this.showStatusBadge = true,
  });

  final RespondentFcCandidate candidate;
  final bool showStatusBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = candidate.effectiveStatus;
    final badgeColor = switch (status) {
      InferenceStatus.complete => const Color(0xFF15803D),
      InferenceStatus.incompleteData => AppTheme.secondaryColor,
      InferenceStatus.noMatchingRule => Colors.blueGrey,
      InferenceStatus.inferenceError => theme.colorScheme.error,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor:
                  theme.colorScheme.primary.withValues(alpha: 0.10),
              child: Text(
                candidate.fullName.isNotEmpty
                    ? candidate.fullName.substring(0, 1).toUpperCase()
                    : 'M',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    candidate.fullName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'NIM ${candidate.nim} • ${candidate.respondentCode}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${candidate.studyProgramName} (${candidate.concentrationName}) • Angkatan ${candidate.cohortYear} • ${candidate.classType.dbValue}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (showStatusBadge) ...[
                    const SizedBox(height: 10),
                    StatusBadge(
                      label: status.label,
                      color: badgeColor,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
