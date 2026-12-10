import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/consultation_record.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../repositories/knowledge_base_repository.dart';
import '../../../services/auth_service.dart';
import '../../../shared/widgets/status_badge.dart';

class ConsultationDetailScreen extends ConsumerWidget {
  const ConsultationDetailScreen({
    super.key,
    required this.candidate,
  });

  final RespondentFcCandidate candidate;

  Future<void> _saveAnalysis(BuildContext context, WidgetRef ref) async {
    final item = await ref
        .read(analysisHistoryRepositoryProvider)
        .saveAnalysis(candidate);
    ref.invalidate(analysisHistoryProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Riwayat analisis ${candidate.fullName} (${item.kbVersion}) tersimpan.',
        ),
      ),
    );
  }

  Future<void> _openConsultationDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final notesController = TextEditingController();
    var selectedStatus = ConsultationFollowUpStatus.completed;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Catat Tindak Lanjut Konsultasi PA'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${candidate.fullName} (${candidate.nim})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<ConsultationFollowUpStatus>(
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status Tindak Lanjut',
                      ),
                      items: ConsultationFollowUpStatus.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => selectedStatus = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Catatan Konsultasi Dosen PA',
                        hintText:
                            'Tuliskan hasil diskusi, kesepakatan belajar, atau rencana tindak lanjut...',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    if (notesController.text.trim().isEmpty) return;
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: const Text('Simpan Catatan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      final profile = ref.read(currentProfileProvider).value;
      await ref.read(analysisHistoryRepositoryProvider).saveConsultation(
            candidate: candidate,
            advisorName: profile?.fullName ?? 'Dosen PA',
            notes: notesController.text,
            followUpStatus: selectedStatus,
          );
      ref.invalidate(consultationRecordsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Catatan konsultasi Dosen PA berhasil disimpan.'),
          ),
        );
      }
    }
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fc = candidate.fcResult;
    final kb = ref.watch(knowledgeBaseProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Inferensi Forward Chaining'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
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
                            Text(
                              '${candidate.nim} • ${candidate.respondentCode}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '${candidate.studyProgramName} (${candidate.concentrationName}) • Angkatan ${candidate.cohortYear}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: candidate.effectiveStatus.label,
                        color: candidate.isEligible
                            ? Colors.green.shade700
                            : AppTheme.secondaryColor,
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _InputBox(
                          label: 'IPK',
                          value: AppFormatters.formatGpa(candidate.gpa),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _InputBox(
                          label: 'Kehadiran (${candidate.completedSemesters}/4)',
                          value: AppFormatters.formatAttendance(
                            candidate.attendanceAverage,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _InputBox(
                          label: 'Self-Efficacy',
                          value: AppFormatters.formatSelfEfficacy(
                            candidate.selfEfficacyScore,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (candidate.dimensionScores.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Informasi Pendukung — Rata-rata 4 Dimensi TIASS:',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final entry in candidate.dimensionScores.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Text(
                              entry.value.toStringAsFixed(2),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!candidate.isEligible)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Data Belum Memenuhi Syarat Inferensi',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    for (final issue in candidate.eligibilityIssues)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $issue'),
                      ),
                  ],
                ),
              ),
            )
          else if (fc != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Fakta Awal (Working Memory Awal)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final code in fc.initialFacts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.label_important_outline,
                              size: 18,
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    code,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (kb?.findFact(code) != null)
                                    Text(
                                      kb!.findFact(code)!.description,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2. Alur Penalaran Forward Chaining (Iterasi)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (fc.iterations.isEmpty)
                      const Text('Tidak ada aturan yang terpicu.')
                    else
                      for (final step in fc.iterations)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.dividerColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Iterasi ${step.iterationNumber} — ${step.firedRuleCode}: ${step.firedRuleName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'IF: ${step.matchedConditions.join(" AND ")}',
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                'THEN (Fakta Baru): ${step.producedFacts.isEmpty ? "(sudah ada)" : step.producedFacts.join(", ")}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Working Memory: ${step.workingMemorySnapshot.join(", ")}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3. Rekomendasi Pendampingan Akademik',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (fc.recommendations.isEmpty)
                      const Text(
                        'Status: no_matching_rule — Belum ada aturan yang menghasilkan rekomendasi untuk kombinasi fakta ini.',
                      )
                    else
                      for (final resolved in fc.recommendations)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: AppTheme.primaryColor.withValues(alpha: 0.05),
                            border: Border.all(
                              color: AppTheme.primaryColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                resolved.recommendation.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(resolved.recommendation.description),
                              const SizedBox(height: 6),
                              Text(
                                'Dipicu oleh aturan: ${resolved.triggeredByRuleCodes.join(", ")}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              for (final step
                                  in resolved.recommendation.actionSteps)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    '• $step',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _saveAnalysis(context, ref),
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Simpan Analisis'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _openConsultationDialog(context, ref),
                    icon: const Icon(Icons.note_add_outlined),
                    label: const Text('Catat Konsultasi PA'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InputBox extends StatelessWidget {
  const _InputBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
