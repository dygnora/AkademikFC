import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/expert_system/fc_models.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../repositories/knowledge_base_repository.dart';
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Gagal mengambil data mahasiswa. Pastikan RPC lookup_student_fc_by_nim sudah aktif.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LoginScreen(),
                ),
              );
            },
            icon: const Icon(Icons.login, color: Colors.white),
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
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppTheme.primaryColor
                                  .withValues(alpha: 0.12),
                              child: const Icon(
                                Icons.school_outlined,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cek Rekomendasi Pendampingan Akademik',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    AppConstants.appSubtitle,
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
                        const StatusBadge(
                          label: 'Model Simulasi • Belum Divalidasi Pakar',
                          color: AppTheme.secondaryColor,
                          icon: Icons.science_outlined,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _nimController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _lookup(),
                          decoration: const InputDecoration(
                            labelText: 'Nomor Induk Mahasiswa (NIM)',
                            hintText: 'Contoh: 1124160250',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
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
                                : const Icon(Icons.search),
                            label: const Text('Cek Rekomendasi'),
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
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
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
                            'NIM tidak ditemukan',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pastikan NIM sudah terdaftar pada data AkademikQ.',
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
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${candidate.nim} • ${candidate.studyProgramName} (${candidate.cohortYear})',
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
                    label: 'Data Belum Lengkap',
                    color: AppTheme.secondaryColor,
                    icon: Icons.warning_amber_rounded,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Rekomendasi Forward Chaining belum dapat dijalankan karena:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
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
                    label: fc.status.label,
                    color: fc.status == InferenceStatus.complete
                        ? Colors.green.shade700
                        : AppTheme.secondaryColor,
                    icon: Icons.check_circle_outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Fakta Awal Terdeteksi:',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final code in fc.initialFacts)
                        Chip(
                          label: Text(
                            code,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Rekomendasi Pendampingan Akademik:',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (fc.recommendations.isEmpty)
                    const Text(
                      'Belum ada aturan yang cocok untuk kombinasi fakta saat ini. Silakan konsultasikan langsung dengan Dosen PA.',
                    )
                  else
                    for (final rec in fc.recommendations)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.25),
                          ),
                          color: AppTheme.primaryColor.withValues(alpha: 0.04),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.recommendation.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(rec.recommendation.description),
                            const SizedBox(height: 8),
                            for (final step in rec.recommendation.actionSteps)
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
                  const SizedBox(height: 8),
                  Text(
                    'Catatan: Rekomendasi ini merupakan alat bantu keputusan akademik awal, bukan diagnosis psikologis, dan tetap memerlukan diskusi bersama Dosen PA.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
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
