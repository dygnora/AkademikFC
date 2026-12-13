import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/expert_system/fc_models.dart';
import '../../../models/consultation_record.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/mentoring_distribution_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../consultation_detail/screens/consultation_detail_screen.dart';
import '../../guided_consultation/screens/guided_consultation_screen.dart';

enum _CandidateFilter {
  all('Semua'),
  needsFollowUp('Belum Ditindaklanjuti'),
  priorityEval('Evaluasi / Terpadu'),
  focusedSupport('Dukungan Terarah'),
  maintenance('Pemeliharaan'),
  eligible('Siap Analisis'),
  incomplete('Data Belum Lengkap');

  const _CandidateFilter(this.label);
  final String label;
}

enum _CandidateSort {
  interventionPriority('Prioritas Pendampingan'),
  nameAsc('Nama A–Z');

  const _CandidateSort(this.label);
  final String label;
}

/// Primary Academic Advisor (PA) monitoring view inside [MainShellScreen].
class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  _CandidateFilter _filter = _CandidateFilter.all;
  _CandidateSort _sort = _CandidateSort.interventionPriority;
  String? _selectedProdi;
  int? _selectedCohort;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    ref.invalidate(candidatesProvider);
    ref.invalidate(consultationRecordsProvider);
    try {
      await ref.read(candidatesProvider.future);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat ulang: $e')),
        );
      }
    }
  }

  bool _isPriorityEval(RespondentFcCandidate c) {
    final codes =
        c.fcResult?.recommendations.map((r) => r.recommendation.code).toSet() ??
            const {};
    return codes.contains('REC_KONSULTASI_TERPADU') ||
        codes.contains('REC_EVALUASI_AKADEMIK');
  }

  bool _isFocusedSupport(RespondentFcCandidate c) {
    if (!c.isEligible || _isPriorityEval(c)) return false;
    final codes =
        c.fcResult?.recommendations.map((r) => r.recommendation.code).toSet() ??
            const {};
    return codes.contains('REC_PEMANTAUAN_KEHADIRAN') ||
        codes.contains('REC_STRATEGI_BELAJAR') ||
        codes.contains('REC_DUKUNGAN_SELF_EFFICACY');
  }

  bool _isMaintenance(RespondentFcCandidate c) {
    if (!c.isEligible || _isPriorityEval(c) || _isFocusedSupport(c)) {
      return false;
    }
    final codes =
        c.fcResult?.recommendations.map((r) => r.recommendation.code).toSet() ??
            const {};
    return codes.contains('REC_PEMELIHARAAN_PRESTASI');
  }

  int _interventionRank(RespondentFcCandidate c) {
    if (!c.isEligible) return 4;
    if (_isPriorityEval(c)) return 0;
    if (_isFocusedSupport(c)) return 1;
    if (_isMaintenance(c)) return 2;
    return 3;
  }

  int _followUpRank(
    RespondentFcCandidate c,
    Map<String, ConsultationRecord> latestConsultationByStudent,
  ) {
    final rec = latestConsultationByStudent[c.respondentId];
    if (rec == null) return 0;
    return switch (rec.followUpStatus) {
      ConsultationFollowUpStatus.scheduled => 1,
      ConsultationFollowUpStatus.inProgress => 1,
      ConsultationFollowUpStatus.completed => 2,
    };
  }

  List<RespondentFcCandidate> _applyFiltersAndSort(
    List<RespondentFcCandidate> candidates,
    Map<String, ConsultationRecord> latestConsultationByStudent,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    final consultedIds = latestConsultationByStudent.keys.toSet();
    final result = candidates.where((c) {
      final matchesQuery = q.isEmpty ||
          c.fullName.toLowerCase().contains(q) ||
          c.nim.toLowerCase().contains(q) ||
          c.respondentCode.toLowerCase().contains(q);
      final matchesProdi =
          _selectedProdi == null || c.studyProgramName == _selectedProdi;
      final matchesCohort =
          _selectedCohort == null || c.cohortYear == _selectedCohort;
      final matchesFilter = switch (_filter) {
        _CandidateFilter.all => true,
        _CandidateFilter.needsFollowUp =>
          c.isEligible && !consultedIds.contains(c.respondentId),
        _CandidateFilter.priorityEval => _isPriorityEval(c),
        _CandidateFilter.focusedSupport => _isFocusedSupport(c),
        _CandidateFilter.maintenance => _isMaintenance(c),
        _CandidateFilter.eligible => c.isEligible,
        _CandidateFilter.incomplete => !c.isEligible,
      };
      return matchesQuery && matchesProdi && matchesCohort && matchesFilter;
    }).toList();

    result.sort((a, b) {
      switch (_sort) {
        case _CandidateSort.interventionPriority:
          final tierCmp = _interventionRank(a).compareTo(_interventionRank(b));
          if (tierCmp != 0) return tierCmp;
          if (a.isEligible && b.isEligible) {
            final followCmp = _followUpRank(a, latestConsultationByStudent)
                .compareTo(_followUpRank(b, latestConsultationByStudent));
            if (followCmp != 0) return followCmp;
          }
          return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
        case _CandidateSort.nameAsc:
          return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      }
    });

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final candidatesAsync = ref.watch(candidatesProvider);
    final consultations =
        ref.watch(consultationRecordsProvider).value ?? const [];
    final theme = Theme.of(context);

    final latestConsultationByStudent = <String, ConsultationRecord>{};
    for (final rec in consultations) {
      final existing = latestConsultationByStudent[rec.respondentId];
      if (existing == null ||
          rec.consultationDate.isAfter(existing.consultationDate)) {
        latestConsultationByStudent[rec.respondentId] = rec;
      }
    }
    final consultedIds = latestConsultationByStudent.keys.toSet();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: candidatesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            EmptyStateView(
              icon: Icons.cloud_off_outlined,
              title: 'Gagal memuat data dari Supabase',
              subtitle: '$err',
            ),
          ],
        ),
        data: (candidates) {
          final prodiOptions = candidates
              .map((c) => c.studyProgramName)
              .toSet()
              .toList()
            ..sort();
          final cohortOptions = candidates
              .map((c) => c.cohortYear)
              .toSet()
              .toList()
            ..sort((a, b) => b.compareTo(a));

          final filtered =
              _applyFiltersAndSort(candidates, latestConsultationByStudent);
          final eligibleCount = candidates.where((c) => c.isEligible).length;
          final incompleteCount = candidates.length - eligibleCount;
          final followedUpCount = candidates
              .where((c) => consultedIds.contains(c.respondentId))
              .length;
          final priorityEvalCount = candidates.where(_isPriorityEval).length;
          final focusedSupportCount =
              candidates.where(_isFocusedSupport).length;
          final maintenanceCount = candidates.where(_isMaintenance).length;

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 760;
              final horizontalPadding = isWide
                  ? ((constraints.maxWidth - 1040)
                          .clamp(32.0, double.infinity)) /
                      2
                  : 16.0;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      16,
                      horizontalPadding,
                      12,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isWide)
                            Row(
                              children: [
                                Expanded(
                                  child: _StatTile(
                                    label: 'Total Mahasiswa',
                                    value: '${candidates.length}',
                                    color: theme.colorScheme.primary,
                                    icon: Icons.groups_outlined,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _StatTile(
                                    label: 'Siap Analisis',
                                    value: '$eligibleCount',
                                    color: const Color(0xFF15803D),
                                    icon: Icons.check_circle_outline,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _StatTile(
                                    label: 'Belum Lengkap',
                                    value: '$incompleteCount',
                                    color: AppTheme.secondaryColor,
                                    icon: Icons.pending_actions_outlined,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _StatTile(
                                    label: 'Ditindaklanjuti PA',
                                    value: '$followedUpCount',
                                    color: theme.colorScheme.tertiary,
                                    icon: Icons.handshake_outlined,
                                  ),
                                ),
                              ],
                            )
                          else
                            Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatTile(
                                        label: 'Total Mahasiswa',
                                        value: '${candidates.length}',
                                        color: theme.colorScheme.primary,
                                        icon: Icons.groups_outlined,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _StatTile(
                                        label: 'Siap Analisis',
                                        value: '$eligibleCount',
                                        color: const Color(0xFF15803D),
                                        icon: Icons.check_circle_outline,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatTile(
                                        label: 'Belum Lengkap',
                                        value: '$incompleteCount',
                                        color: AppTheme.secondaryColor,
                                        icon: Icons.pending_actions_outlined,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _StatTile(
                                        label: 'Ditindaklanjuti PA',
                                        value: '$followedUpCount',
                                        color: theme.colorScheme.tertiary,
                                        icon: Icons.handshake_outlined,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          const SizedBox(height: 10),
                          MentoringDistributionBar(
                            priorityEvalCount: priorityEvalCount,
                            focusedSupportCount: focusedSupportCount,
                            maintenanceCount: maintenanceCount,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'Cari nama, NIM, atau kode responden...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                      icon: const Icon(Icons.clear),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (prodiOptions.isNotEmpty)
                                Expanded(
                                  flex: 3,
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: _selectedProdi,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Program Studi',
                                      isDense: true,
                                      prefixIcon: Icon(Icons.school_outlined),
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Semua Prodi'),
                                      ),
                                      ...prodiOptions.map(
                                        (p) => DropdownMenuItem<String?>(
                                          value: p,
                                          child: Text(
                                            p,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => _selectedProdi = v),
                                  ),
                                ),
                              if (prodiOptions.isNotEmpty &&
                                  cohortOptions.isNotEmpty)
                                const SizedBox(width: 8),
                              if (cohortOptions.isNotEmpty)
                                Expanded(
                                  flex: 2,
                                  child: DropdownButtonFormField<int?>(
                                    initialValue: _selectedCohort,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Angkatan',
                                      isDense: true,
                                    ),
                                    items: [
                                      const DropdownMenuItem<int?>(
                                        value: null,
                                        child: Text('Semua'),
                                      ),
                                      ...cohortOptions.map(
                                        (y) => DropdownMenuItem<int?>(
                                          value: y,
                                          child: Text('$y'),
                                        ),
                                      ),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => _selectedCohort = v),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<_CandidateSort>(
                            initialValue: _sort,
                            decoration: const InputDecoration(
                              labelText: 'Urutkan Daftar',
                              isDense: true,
                              prefixIcon: Icon(Icons.sort_rounded),
                            ),
                            items: _CandidateSort.values
                                .map(
                                  (s) => DropdownMenuItem<_CandidateSort>(
                                    value: s,
                                    child: Text(s.label),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _sort = v);
                            },
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _CandidateFilter.values.map((f) {
                                final selected = _filter == f;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FilterChip(
                                    label: Text(f.label),
                                    selected: selected,
                                    onSelected: (_) =>
                                        setState(() => _filter = f),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (filtered.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      sliver: const SliverToBoxAdapter(
                        child: EmptyStateView(
                          icon: Icons.search_off,
                          title: 'Tidak ada mahasiswa yang cocok',
                          subtitle:
                              'Coba ubah kata kunci pencarian atau filter status.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        0,
                        horizontalPadding,
                        24,
                      ),
                      sliver: SliverList.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final candidate = filtered[index];
                          final latestCons = latestConsultationByStudent[
                              candidate.respondentId];
                          return _CandidateCard(
                            candidate: candidate,
                            latestConsultation: latestCons,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ConsultationDetailScreen(
                                    candidate: candidate,
                                  ),
                                ),
                              );
                            },
                            onStartConsultation: candidate.isEligible
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            GuidedConsultationScreen(
                                          candidate: candidate,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({
    required this.candidate,
    required this.latestConsultation,
    required this.onTap,
    this.onStartConsultation,
  });

  final RespondentFcCandidate candidate;
  final ConsultationRecord? latestConsultation;
  final VoidCallback onTap;
  final VoidCallback? onStartConsultation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final analysisStatus = candidate.effectiveStatus;
    final analysisColor = switch (analysisStatus) {
      InferenceStatus.complete => const Color(0xFF15803D),
      InferenceStatus.incompleteData => AppTheme.secondaryColor,
      InferenceStatus.noMatchingRule => Colors.blueGrey,
      InferenceStatus.inferenceError => theme.colorScheme.error,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          candidate.fullName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${candidate.nim} • ${candidate.studyProgramName} (${candidate.cohortYear})',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: analysisStatus.label,
                    color: analysisColor,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    'IPK: ${AppFormatters.formatGpa(candidate.gpa)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    'Kehadiran: ${AppFormatters.formatAttendance(candidate.attendanceAverage)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    'Self-Efficacy: ${AppFormatters.formatSelfEfficacy(candidate.selfEfficacyScore)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (candidate.isEligible)
                Text(
                  'Rekomendasi utama: ${candidate.primaryRecommendationTitle} (${candidate.fcResult?.recommendations.length ?? 0})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Text(
                  'Belum lengkap: ${candidate.eligibilityIssues.first}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.secondaryColor,
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: latestConsultation == null
                        ? 'PA: Belum Ditindaklanjuti'
                        : 'PA: ${latestConsultation!.followUpStatus.label}',
                    color: latestConsultation == null
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.primary,
                    icon: latestConsultation == null
                        ? Icons.schedule_outlined
                        : Icons.handshake_outlined,
                  ),
                  if (onStartConsultation != null)
                    TextButton.icon(
                      onPressed: onStartConsultation,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.forum_outlined, size: 16),
                      label: const Text('Mulai Konsultasi'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
