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
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LoginScreen(),
                ),
              );
            },
            icon: const Icon(Icons.login_rounded, color: Colors.white),
            label: const Text(
              'Dosen PA',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Layanan Rekomendasi Pendampingan Akademik',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Masukkan NIM Anda untuk melihat ringkasan kondisi akademik dan jenis pendampingan yang disarankan bersama Dosen Pembimbing Akademik (PA).',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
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
                if (_errorMessage != null)
                  Card(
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
                  )
                else if (_hasSearched && !_isLoading && _candidate == null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(Icons.person_search_outlined, size: 42),
                          SizedBox(height: 8),
                          Text(
                            'Data Mahasiswa Tidak Ditemukan',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pastikan NIM yang Anda masukkan sudah benar dan terdaftar pada sistem.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_candidate != null)
                  _StudentResultView(candidate: _candidate!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentResultView extends StatelessWidget {
  const _StudentResultView({required this.candidate});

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
                Text(
                  candidate.fullName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'NIM ${candidate.nim} • ${candidate.studyProgramName} • Angkatan ${candidate.cohortYear}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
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
