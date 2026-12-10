import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/expert_system/fc_models.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../services/auth_service.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../consultation_detail/screens/consultation_detail_screen.dart';
import '../../history/screens/history_screen.dart';
import '../../knowledge_base/screens/knowledge_base_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _searchQuery = '';
  String _selectedProdi = 'Semua';
  String _selectedStatusFilter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final candidatesAsync = ref.watch(candidatesProvider);
    final historyAsync = ref.watch(analysisHistoryProvider);
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: Colors.white,
                    ),
                    children: [
                      TextSpan(text: 'Akademik'),
                      TextSpan(
                        text: 'FC',
                        style: TextStyle(color: AppTheme.amberHighlight),
                      ),
                    ],
                  ),
                ),
                const Text(
                  AppConstants.appSubtitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Audit Knowledge Base',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const KnowledgeBaseScreen(),
                ),
              );
            },
            icon: const Icon(Icons.rule_folder_outlined),
          ),
          IconButton(
            tooltip: 'Riwayat Analisis & Konsultasi',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HistoryScreen(),
                ),
              );
            },
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: isDark ? 'Mode Terang (Day)' : 'Mode Gelap (Night)',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () async {
              await ref.read(authServiceProvider).signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(candidatesProvider);
          ref.invalidate(analysisHistoryProvider);
        },
        child: candidatesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => EmptyStateView(
            icon: Icons.error_outline,
            title: 'Gagal Memuat Data Akademik',
            subtitle: err.toString(),
          ),
          data: (candidates) {
            final prodiOptions = <String>{
              'Semua',
              ...candidates.map((e) => e.studyProgramName),
            }.toList();

            final filtered = candidates.where((c) {
              final q = _searchQuery.trim().toLowerCase();
              final matchesQuery = q.isEmpty ||
                  c.fullName.toLowerCase().contains(q) ||
                  c.nim.toLowerCase().contains(q) ||
                  c.respondentCode.toLowerCase().contains(q);
              final matchesProdi = _selectedProdi == 'Semua' ||
                  c.studyProgramName == _selectedProdi;
              final matchesStatus = switch (_selectedStatusFilter) {
                'Siap Dianalisis' => c.isEligible,
                'Belum Lengkap' => !c.isEligible,
                _ => true,
              };
              return matchesQuery && matchesProdi && matchesStatus;
            }).toList();

            final eligibleCount = candidates.where((c) => c.isEligible).length;
            final incompleteCount = candidates.length - eligibleCount;
            final historyCount = historyAsync.value?.length ?? 0;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (profileAsync.value != null)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                AppTheme.primaryColor.withValues(alpha: 0.12),
                            child: const Icon(
                              Icons.person_outline,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profileAsync.value!.fullName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                StatusBadge(
                                  label: profileAsync.value!.role.dbValue
                                      .toUpperCase(),
                                  icon: profileAsync.value!.isAdmin
                                      ? Icons.verified_user_outlined
                                      : Icons.assignment_ind_outlined,
                                  color: AppTheme.primaryColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                GridView.count(
                  crossAxisCount: MediaQuery.of(context).size.width > 640 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.9,
                  children: [
                    _StatCard(
                      label: 'Total Responden',
                      value: '${candidates.length}',
                      color: AppTheme.primaryColor,
                      icon: Icons.groups_outlined,
                    ),
                    _StatCard(
                      label: 'Siap Dianalisis',
                      value: '$eligibleCount',
                      color: Colors.green.shade700,
                      icon: Icons.check_circle_outline,
                    ),
                    _StatCard(
                      label: 'Belum Lengkap',
                      value: '$incompleteCount',
                      color: AppTheme.secondaryColor,
                      icon: Icons.pending_actions_outlined,
                    ),
                    _StatCard(
                      label: 'Riwayat Analisis',
                      value: '$historyCount',
                      color: theme.colorScheme.tertiary,
                      icon: Icons.history_edu_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari Nama, NIM, atau Kode Responden...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedProdi,
                        decoration: const InputDecoration(
                          labelText: 'Program Studi',
                          isDense: true,
                        ),
                        items: prodiOptions
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(
                                  p,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedProdi = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedStatusFilter,
                        decoration: const InputDecoration(
                          labelText: 'Kelengkapan',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Semua', child: Text('Semua')),
                          DropdownMenuItem(
                            value: 'Siap Dianalisis',
                            child: Text('Siap Dianalisis'),
                          ),
                          DropdownMenuItem(
                            value: 'Belum Lengkap',
                            child: Text('Belum Lengkap'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedStatusFilter = v);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  const EmptyStateView(
                    icon: Icons.search_off,
                    title: 'Tidak ada responden yang cocok',
                    subtitle: 'Coba ubah kata kunci pencarian atau filter.',
                  )
                else
                  for (final candidate in filtered)
                    _CandidateCard(
                      candidate: candidate,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ConsultationDetailScreen(
                              candidate: candidate,
                            ),
                          ),
                        );
                      },
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({required this.candidate, required this.onTap});

  final RespondentFcCandidate candidate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = candidate.effectiveStatus;
    final badgeColor = switch (status) {
      InferenceStatus.complete => Colors.green.shade700,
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
                        Text(
                          '${candidate.nim} • ${candidate.respondentCode} • ${candidate.studyProgramName}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(
                    label: status.label,
                    color: badgeColor,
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
                    'SE: ${AppFormatters.formatSelfEfficacy(candidate.selfEfficacyScore)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (candidate.isEligible)
                Text(
                  'Utama: ${candidate.primaryRecommendationTitle} (${candidate.fcResult?.recommendations.length ?? 0} rekomendasi)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Text(
                  'Kekurangan: ${candidate.eligibilityIssues.first}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.secondaryColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
