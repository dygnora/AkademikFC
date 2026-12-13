import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/expert_system/fc_models.dart';
import '../../../domain/expert_system/recommendation_presentation.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../repositories/knowledge_base_repository.dart';
import '../../../shared/widgets/recommendation_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/screens/login_screen.dart';

class StudentLookupScreen extends ConsumerStatefulWidget {
  const StudentLookupScreen({super.key});

  @override
  ConsumerState<StudentLookupScreen> createState() =>
      _StudentLookupScreenState();
}

class _StudentLookupScreenState extends ConsumerState<StudentLookupScreen> {
  final _nimController = TextEditingController();
  bool _isLoading = false;
  bool _hasSearched = false;
  String? _errorMessage;
  RespondentFcCandidate? _candidate;

  @override
  void dispose() {
    _nimController.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final nim = _nimController.text.trim();
    if (nim.isEmpty) {
      setState(() {
        _errorMessage = 'Masukkan NIM Anda terlebih dahulu.';
      });
      return;
    }
    if (nim.length < 5) {
      setState(() {
        _errorMessage = 'Format NIM terlalu pendek. Periksa kembali NIM Anda.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _errorMessage = null;
      _candidate = null;
    });

    try {
      final kb = await ref.read(knowledgeBaseProvider.future);
      final result = await ref
          .read(academicDataRepositoryProvider)
          .fetchCandidateByNim(nim, knowledgeBase: kb);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _candidate = result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Gagal mengambil data layanan akademik. Periksa koneksi internet Anda atau coba lagi nanti.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(
                Icons.school_rounded,
                size: 18,
                color: AppTheme.amberHighlight,
              ),
            ),
            const SizedBox(width: 10),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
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
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                );
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Dosen PA'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeroBanner(isDark: isDark),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cari Data Mahasiswa',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Gunakan Nomor Induk Mahasiswa (NIM) yang terdaftar pada sistem AkademikQ.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _nimController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _lookup(),
                          decoration: InputDecoration(
                            labelText: 'Nomor Induk Mahasiswa (NIM)',
                            hintText: 'Contoh: 1124160250',
                            prefixIcon: const Icon(Icons.badge_outlined),
                            suffixIcon: _nimController.text.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _nimController.clear();
                                      setState(() {
                                        _errorMessage = null;
                                        _hasSearched = false;
                                        _candidate = null;
                                      });
                                    },
                                    icon: const Icon(Icons.clear),
                                  )
                                : null,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _isLoading ? null : _lookup,
                            icon: _isLoading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.search_rounded),
                            label: Text(
                              _isLoading
                                  ? 'Memeriksa Data...'
                                  : 'Lihat Rekomendasi Pendampingan',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _buildBodySection(theme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBodySection(ThemeData theme) {
    if (_errorMessage != null) {
      return Card(
        key: const ValueKey('error'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_hasSearched && !_isLoading && _candidate == null) {
      return Card(
        key: const ValueKey('not_found'),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Icon(
                Icons.person_search_outlined,
                size: 44,
                color: theme.colorScheme.primary.withValues(alpha: 0.75),
              ),
              const SizedBox(height: 10),
              const Text(
                'Data Mahasiswa Tidak Ditemukan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                'Pastikan NIM yang Anda masukkan sudah benar dan terdaftar pada sistem.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_candidate != null) {
      return _StudentResultView(
        key: ValueKey(_candidate!.nim),
        candidate: _candidate!,
      );
    }

    return const _HowItWorksSection(key: ValueKey('guide'));
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF7F1D1D), Color(0xFF450A0A)]
              : const [Color(0xFF991B1B), Color(0xFF7F1D1D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.24),
              ),
            ),
            child: const Icon(
              Icons.psychology_alt_rounded,
              color: AppTheme.amberHighlight,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Layanan Pendampingan Akademik',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Periksa ringkasan kondisi studi dan rekomendasi bimbingan akademik yang sesuai untuk didiskusikan bersama Dosen PA Anda.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksSection extends StatelessWidget {
  const _HowItWorksSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Alur Layanan Mahasiswa',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const _GuideStepRow(
              number: '1',
              title: 'Masukkan NIM Anda',
              subtitle:
                  'Sistem memeriksa kelengkapan data IPK, kehadiran 4 semester, dan kuesioner Self-Efficacy.',
            ),
            const SizedBox(height: 10),
            const _GuideStepRow(
              number: '2',
              title: 'Pahami Ringkasan Kondisi',
              subtitle:
                  'Lihat gambaran kondisi akademik Anda secara objektif tanpa istilah teknis.',
            ),
            const SizedBox(height: 10),
            const _GuideStepRow(
              number: '3',
              title: 'Ikuti Arahan Pendampingan',
              subtitle:
                  'Gunakan rekomendasi sebagai bahan persiapan diskusi bersama Dosen Pembimbing Akademik.',
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideStepRow extends StatelessWidget {
  const _GuideStepRow({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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

class _StudentResultView extends StatelessWidget {
  const _StudentResultView({super.key, required this.candidate});

  final RespondentFcCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fc = candidate.fcResult;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor:
                          theme.colorScheme.primary.withValues(alpha: 0.12),
                      child: Text(
                        candidate.fullName.isNotEmpty
                            ? candidate.fullName.substring(0, 1).toUpperCase()
                            : 'M',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                          const SizedBox(height: 2),
                          Text(
                            'NIM ${candidate.nim} • ${candidate.studyProgramName} • Angkatan ${candidate.cohortYear}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetricChip(
                      label: 'IPK',
                      value: AppFormatters.formatGpa(candidate.gpa),
                    ),
                    _MetricChip(
                      label: 'Kehadiran',
                      value: AppFormatters.formatAttendance(
                        candidate.attendanceAverage,
                      ),
                    ),
                    _MetricChip(
                      label: 'Self-Efficacy',
                      value: AppFormatters.formatSelfEfficacy(
                        candidate.selfEfficacyScore,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!candidate.isEligible)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusBadge(
                    label: 'Data Akademik Belum Lengkap',
                    color: AppTheme.secondaryColor,
                    icon: Icons.warning_amber_rounded,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Rekomendasi pendampingan belum dapat ditampilkan karena masih terdapat data yang belum lengkap:',
                    style: TextStyle(fontWeight: FontWeight.w600),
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
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(
                    label: fc.status == InferenceStatus.complete
                        ? 'Rekomendasi Tersedia'
                        : fc.status.label,
                    color: fc.status == InferenceStatus.complete
                        ? const Color(0xFF15803D)
                        : AppTheme.secondaryColor,
                    icon: fc.status == InferenceStatus.complete
                        ? Icons.check_circle_outline
                        : Icons.info_outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Ringkasan Kondisi Akademik Anda',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final bullet
                      in RecommendationPresentationHelper
                          .buildPlainConditionBullets(fc))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $bullet', style: theme.textTheme.bodySmall),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (fc.recommendations.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Belum ada rekomendasi otomatis yang cocok untuk kondisi saat ini. Silakan jadwalkan diskusi langsung dengan Dosen PA Anda.',
                ),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Rekomendasi Pendampingan Akademik',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            for (var i = 0; i < fc.recommendations.length; i++)
              RecommendationCard(
                resolved: fc.recommendations[i],
                priorityRank: i + 1,
                isPrimary: i == 0,
                showAdvisorSteps: false,
                showRuleTrace: false,
              ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Catatan: Informasi ini merupakan panduan awal pendampingan akademik, bukan diagnosis psikologis, dan sebaiknya didiskusikan langsung bersama Dosen PA Anda.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }
}
