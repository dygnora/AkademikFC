import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/expert_system/recommendation_presentation.dart';
import '../../../models/consultation_record.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../repositories/knowledge_base_repository.dart';
import '../../../services/auth_service.dart';
import '../../../shared/widgets/indicator_metric_card.dart';
import '../../../shared/widgets/inference_timeline.dart';
import '../../../shared/widgets/pdf_export_sheet.dart';
import '../../../shared/widgets/recommendation_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/student_profile_header.dart';
import '../../guided_consultation/screens/guided_consultation_screen.dart';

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
          'Snapshot analisis ${candidate.fullName} (${item.kbVersion}) tersimpan.',
        ),
      ),
    );
  }

  Future<void> _openConsultationDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final profile = ref.read(currentProfileProvider).value;
    final advisorController = TextEditingController(
      text: profile?.fullName ?? 'Dosen PA',
    );
    final notesController = TextEditingController();
    final agreedActionsController = TextEditingController();
    var consultationDate = DateTime.now();
    DateTime? nextConsultationDate;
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${candidate.fullName} (${candidate.nim})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: advisorController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Dosen PA',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: const Text('Tanggal Konsultasi'),
                      subtitle: Text(
                        AppFormatters.formatDateTime(consultationDate),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: consultationDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() {
                            consultationDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              consultationDate.hour,
                              consultationDate.minute,
                            );
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 6),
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
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Ringkasan Diskusi Konsultasi *',
                        hintText:
                            'Tuliskan pokok pembahasan bersama mahasiswa...',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: agreedActionsController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Kesepakatan Tindak Lanjut',
                        hintText:
                            'Contoh: Mengikuti asistensi & evaluasi UTS bersama PA',
                      ),
                    ),
                    const SizedBox(height: 6),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_repeat_outlined),
                      title: const Text('Jadwal Konsultasi Berikutnya (Opsional)'),
                      subtitle: Text(
                        nextConsultationDate == null
                            ? 'Belum dijadwalkan'
                            : AppFormatters.formatDateTime(
                                nextConsultationDate!,
                              ),
                      ),
                      trailing: nextConsultationDate != null
                          ? IconButton(
                              onPressed: () =>
                                  setState(() => nextConsultationDate = null),
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: nextConsultationDate ??
                              DateTime.now().add(const Duration(days: 14)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => nextConsultationDate = picked);
                        }
                      },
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
      await ref.read(analysisHistoryRepositoryProvider).saveConsultation(
            candidate: candidate,
            advisorName: advisorController.text,
            notes: notesController.text,
            followUpStatus: selectedStatus,
            consultationDate: consultationDate,
            agreedActions: agreedActionsController.text,
            nextConsultationDate: nextConsultationDate,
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

    advisorController.dispose();
    notesController.dispose();
    agreedActionsController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fc = candidate.fcResult;
    final kb = ref.watch(knowledgeBaseProvider).value;
    final allAnalyses = ref.watch(analysisHistoryProvider).value ?? const [];
    final studentAnalyses = allAnalyses
        .where((a) => a.respondentId == candidate.respondentId)
        .toList()
      ..sort((a, b) => b.analyzedAt.compareTo(a.analyzedAt));

    final allConsultations =
        ref.watch(consultationRecordsProvider).value ?? const [];
    final studentConsultations = allConsultations
        .where((c) => c.respondentId == candidate.respondentId)
        .toList()
      ..sort((a, b) => a.consultationDate.compareTo(b.consultationDate));

    final profile = ref.watch(currentProfileProvider).value;
    final canExportAny = candidate.isEligible ||
        studentAnalyses.isNotEmpty ||
        studentConsultations.isNotEmpty;

    final consultationStatusLabel = studentConsultations.isEmpty
        ? 'Belum Ditindaklanjuti'
        : studentConsultations.last.followUpStatus.label;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pendampingan Mahasiswa'),
        actions: [
          if (canExportAny)
            IconButton(
              tooltip: 'Export PDF',
              onPressed: () {
                showPdfExportSheet(
                  context: context,
                  candidate: candidate,
                  studentAnalyses: studentAnalyses,
                  studentConsultations: studentConsultations,
                  createdByName: profile?.fullName ?? 'Dosen PA / Admin',
                );
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Seksi 1 — Profil Mahasiswa
              StudentProfileHeader(candidate: candidate),
              if (candidate.isEligible) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GuidedConsultationScreen(
                          candidate: candidate,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.forum_outlined),
                  label: const Text('Mulai Konsultasi Terpandu'),
                ),
              ],
              const SizedBox(height: 12),

              // Seksi 2 — Ringkasan Indikator Akademik
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ringkasan Indikator Akademik',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      IndicatorMetricCard(
                        icon: Icons.school_outlined,
                        title: 'Indeks Prestasi Kumulatif (IPK)',
                        valueText: AppFormatters.formatGpa(candidate.gpa),
                        contextText: 'Skala 0.00 – 4.00',
                        progress: candidate.gpa != null
                            ? (candidate.gpa! / 4.0).clamp(0.0, 1.0)
                            : null,
                        statusLabel: candidate.gpa == null
                            ? 'Belum Ada'
                            : candidate.gpa! < 2.75
                                ? 'Perlu Perhatian'
                                : candidate.gpa! <= 3.50
                                    ? 'Cukup / Baik'
                                    : 'Tinggi',
                        statusColor: candidate.gpa == null
                            ? Colors.grey
                            : candidate.gpa! < 2.75
                                ? AppTheme.primaryColor
                                : candidate.gpa! <= 3.50
                                    ? AppTheme.secondaryColor
                                    : const Color(0xFF15803D),
                      ),
                      const SizedBox(height: 14),
                      IndicatorMetricCard(
                        icon: Icons.event_available_outlined,
                        title:
                            'Kehadiran (${candidate.completedSemesters}/4 Semester)',
                        valueText: AppFormatters.formatAttendance(
                          candidate.attendanceAverage,
                        ),
                        contextText: 'Syarat minimal umum 75%',
                        progress: candidate.attendanceAverage != null
                            ? (candidate.attendanceAverage! / 100.0)
                                .clamp(0.0, 1.0)
                            : null,
                        statusLabel: candidate.attendanceAverage == null
                            ? 'Belum Lengkap'
                            : candidate.attendanceAverage! < 75.0
                                ? 'Di Bawah Standar'
                                : 'Memenuhi Standar',
                        statusColor: candidate.attendanceAverage == null
                            ? Colors.grey
                            : candidate.attendanceAverage! < 75.0
                                ? AppTheme.primaryColor
                                : const Color(0xFF15803D),
                      ),
                      const SizedBox(height: 14),
                      IndicatorMetricCard(
                        icon: Icons.psychology_outlined,
                        title: 'Academic Self-Efficacy (TIASS)',
                        valueText: AppFormatters.formatSelfEfficacy(
                          candidate.selfEfficacyScore,
                        ),
                        contextText: 'Skala Likert 1.00 – 4.00',
                        progress: candidate.selfEfficacyScore != null
                            ? ((candidate.selfEfficacyScore! - 1.0) / 3.0)
                                .clamp(0.0, 1.0)
                            : null,
                        statusLabel: candidate.selfEfficacyScore == null
                            ? 'Belum Lengkap'
                            : candidate.selfEfficacyScore! < 2.50
                                ? 'Rendah'
                                : candidate.selfEfficacyScore! < 3.25
                                    ? 'Sedang'
                                    : 'Tinggi',
                        statusColor: candidate.selfEfficacyScore == null
                            ? Colors.grey
                            : candidate.selfEfficacyScore! < 2.50
                                ? AppTheme.primaryColor
                                : candidate.selfEfficacyScore! < 3.25
                                    ? AppTheme.secondaryColor
                                    : const Color(0xFF15803D),
                      ),
                      if (candidate.dimensionScores.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            'Rincian 4 Dimensi TIASS (Informasi Pendukung)',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Hanya skor total Self-Efficacy yang masuk ke aturan inferensi.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          children: [
                            for (final entry
                                in candidate.dimensionScores.entries)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        entry.key,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                    Text(
                                      entry.value.toStringAsFixed(2),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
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
                        const StatusBadge(
                          label: 'Data Belum Memenuhi Syarat Analisis',
                          color: AppTheme.secondaryColor,
                          icon: Icons.warning_amber_rounded,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Analisis rekomendasi belum dapat dijalankan karena:',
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
                // Seksi 3 — Kesimpulan Sistem Pakar
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kesimpulan Sistem Pakar',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          RecommendationPresentationHelper
                              .buildConditionSummary(fc),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Seksi 4 — Rekomendasi Pendampingan Akademik (Prioritas Utama)
                Text(
                  'Rekomendasi Pendampingan Akademik',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (fc.recommendations.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Data lengkap, namun belum ada aturan pada basis pengetahuan yang cocok dengan kombinasi kondisi ini. Lakukan konsultasi langsung bersama Dosen PA.',
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < fc.recommendations.length; i++)
                    RecommendationCard(
                      resolved: fc.recommendations[i],
                      priorityRank: i + 1,
                      isPrimary: i == 0,
                      showAdvisorSteps: true,
                      showRuleTrace: true,
                    ),

                const SizedBox(height: 8),

                // Seksi 5 — Tindak Lanjut Dosen PA
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              'Tindak Lanjut Konsultasi PA',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            StatusBadge(
                              label: consultationStatusLabel,
                              color: studentConsultations.isEmpty
                                  ? AppTheme.secondaryColor
                                  : const Color(0xFF15803D),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (studentConsultations.isEmpty)
                          Text(
                            'Belum ada catatan konsultasi nyata untuk mahasiswa ini. Status konsultasi terpisah dari status analisis otomatis.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        else
                          for (final rec in studentConsultations)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      theme.dividerColor.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${AppFormatters.formatDateTime(rec.consultationDate)} • ${rec.advisorName}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(
                                        label: rec.followUpStatus.label,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    rec.notes,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  if (rec.agreedActions.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Kesepakatan: ${rec.agreedActions}',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                  if (rec.nextConsultationDate != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Jadwal berikutnya: ${AppFormatters.formatDateTime(rec.nextConsultationDate!)}',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 380) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _saveAnalysis(context, ref),
                                    icon: const Icon(Icons.save_outlined),
                                    label: const Text('Simpan Analisis'),
                                  ),
                                  const SizedBox(height: 8),
                                  FilledButton.icon(
                                    onPressed: () =>
                                        _openConsultationDialog(context, ref),
                                    icon: const Icon(Icons.note_add_outlined),
                                    label: const Text('Catat Konsultasi PA'),
                                  ),
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        _saveAnalysis(context, ref),
                                    icon: const Icon(Icons.save_outlined),
                                    label: const Text('Simpan Analisis'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () =>
                                        _openConsultationDialog(context, ref),
                                    icon: const Icon(Icons.note_add_outlined),
                                    label: const Text('Catat Konsultasi PA'),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Seksi 6 — Penjelasan Teknis Forward Chaining (Expandable)
                Card(
                  child: ExpansionTile(
                    leading: Icon(
                      Icons.account_tree_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text(
                      'Jejak Penalaran Teknis (Forward Chaining)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${fc.initialFacts.length} fakta awal • ${fc.iterations.length} iterasi aturan • KB ${fc.kbVersion}',
                      style: theme.textTheme.bodySmall,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      const Divider(),
                      const SizedBox(height: 8),
                      InferenceTimeline(result: fc, knowledgeBase: kb),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
