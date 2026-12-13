import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/expert_system/consultation_questions.dart';
import '../../../domain/expert_system/default_knowledge_base.dart';
import '../../../domain/expert_system/fact_threshold_config.dart';
import '../../../domain/expert_system/fc_models.dart';
import '../../../domain/expert_system/forward_chaining_engine.dart';
import '../../../domain/expert_system/recommendation_presentation.dart';
import '../../../models/consultation_record.dart';
import '../../../models/respondent_fc_candidate.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../services/auth_service.dart';
import '../../../shared/widgets/indicator_metric_card.dart';
import '../../../shared/widgets/inference_timeline.dart';
import '../../../shared/widgets/recommendation_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/student_profile_header.dart';

/// 6-step Guided Expert Consultation (Konsultasi Akademik Terpandu) wizard
/// for authenticated Academic Advisors (Dosen PA).
class GuidedConsultationScreen extends ConsumerStatefulWidget {
  const GuidedConsultationScreen({
    super.key,
    required this.candidate,
  });

  final RespondentFcCandidate candidate;

  @override
  ConsumerState<GuidedConsultationScreen> createState() =>
      _GuidedConsultationScreenState();
}

class _GuidedConsultationScreenState
    extends ConsumerState<GuidedConsultationScreen> {
  static const _stepTitles = [
    'Informasi Mahasiswa',
    'Pertanyaan Terpandu',
    'Tinjau Fakta',
    'Jalankan Inferensi',
    'Hasil & Rekomendasi',
    'Simpan Hasil',
  ];

  int _currentStep = 0;
  final Map<String, String?> _selectedOptions = {};
  ForwardChainingResult? _guidedResult;

  // Step 6 Save state
  bool _saveAnalysisSnapshot = true;
  bool _saveConsultationRecord = true;
  late final TextEditingController _advisorController;
  final _notesController = TextEditingController();
  final _agreedActionsController = TextEditingController();
  DateTime _consultationDate = DateTime.now();
  DateTime? _nextConsultationDate;
  ConsultationFollowUpStatus _followUpStatus =
      ConsultationFollowUpStatus.completed;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(currentProfileProvider).value;
    _advisorController = TextEditingController(
      text: profile?.fullName ?? 'Dosen PA',
    );
  }

  @override
  void dispose() {
    _advisorController.dispose();
    _notesController.dispose();
    _agreedActionsController.dispose();
    super.dispose();
  }

  List<String> _extractAkademikQFacts() {
    final c = widget.candidate;
    if (!c.isEligible) return const [];
    return const FactExtractor().extractInitialFacts(
      AcademicInput(
        gpa: c.gpa!,
        attendance: c.attendanceAverage!,
        selfEfficacy: c.selfEfficacyScore!,
      ),
    );
  }

  List<String> _extractConsultationFacts() {
    return ConsultationQuestionCatalog.extractFacts(_selectedOptions);
  }

  void _runInference() {
    final academicFacts = _extractAkademikQFacts();
    final consultationFacts = _extractConsultationFacts();
    final combinedFacts = [...academicFacts, ...consultationFacts];

    const engine = ForwardChainingEngine();
    final result = engine.evaluateFacts(
      combinedFacts,
      knowledgeBase: DefaultKnowledgeBase.guidedConsultationV2,
    );

    setState(() {
      _guidedResult = result;
      _currentStep = 4;
    });
  }

  Future<void> _saveResults() async {
    if (_guidedResult == null) return;
    if (_saveConsultationRecord && _notesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Isi ringkasan diskusi terlebih dahulu untuk menyimpan catatan konsultasi PA.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(analysisHistoryRepositoryProvider);
      String? savedAnalysisId;

      if (_saveAnalysisSnapshot) {
        final enrichedCandidate = RespondentFcCandidate(
          respondentId: widget.candidate.respondentId,
          respondentCode: widget.candidate.respondentCode,
          fullName: widget.candidate.fullName,
          nim: widget.candidate.nim,
          classType: widget.candidate.classType,
          cohortYear: widget.candidate.cohortYear,
          studyProgramId: widget.candidate.studyProgramId,
          studyProgramName: widget.candidate.studyProgramName,
          concentrationId: widget.candidate.concentrationId,
          concentrationName: widget.candidate.concentrationName,
          assessmentSubmissionId: widget.candidate.assessmentSubmissionId,
          instrumentId: widget.candidate.instrumentId,
          gpa: widget.candidate.gpa,
          assessmentStatus: widget.candidate.assessmentStatus,
          completedSemesters: widget.candidate.completedSemesters,
          attendanceAverage: widget.candidate.attendanceAverage,
          attendanceCompletionStatus:
              widget.candidate.attendanceCompletionStatus,
          selfEfficacyScore: widget.candidate.selfEfficacyScore,
          dimensionScores: widget.candidate.dimensionScores,
          answeredQuestionsCount: widget.candidate.answeredQuestionsCount,
          totalActiveQuestionsCount: widget.candidate.totalActiveQuestionsCount,
          eligibilityIssues: widget.candidate.eligibilityIssues,
          fcResult: _guidedResult,
        );
        final savedItem = await repo.saveAnalysis(enrichedCandidate);
        savedAnalysisId = savedItem.id;
        ref.invalidate(analysisHistoryProvider);
      }

      if (_saveConsultationRecord) {
        await repo.saveConsultation(
          candidate: widget.candidate,
          advisorName: _advisorController.text,
          notes: _notesController.text,
          followUpStatus: _followUpStatus,
          consultationDate: _consultationDate,
          agreedActions: _agreedActionsController.text,
          nextConsultationDate: _nextConsultationDate,
          analysisId: savedAnalysisId,
        );
        ref.invalidate(consultationRecordsProvider);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hasil konsultasi terpandu berhasil disimpan.'),
        ),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = (_currentStep + 1) / _stepTitles.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsultasi Akademik Terpandu'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Langkah ${_currentStep + 1} dari ${_stepTitles.length}: ${_stepTitles[_currentStep]}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'KB v2.0-guided',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildStepBody(context),
                ),
              ),
              _buildBottomBar(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(BuildContext context) {
    switch (_currentStep) {
      case 0:
        return _buildStep1StudentInfo(context);
      case 1:
        return _buildStep2Questions(context);
      case 2:
        return _buildStep3ReviewFacts(context);
      case 3:
        return _buildStep4RunInference(context);
      case 4:
        return _buildStep5Results(context);
      case 5:
        return _buildStep6Save(context);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStep1StudentInfo(BuildContext context) {
    final c = widget.candidate;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentProfileHeader(candidate: c),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data Akademik dari AkademikQ',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Indikator di bawah diambil otomatis dari database AkademikQ dan tidak perlu diisi ulang.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                IndicatorMetricCard(
                  icon: Icons.school_outlined,
                  title: 'Indeks Prestasi Kumulatif (IPK)',
                  valueText: AppFormatters.formatGpa(c.gpa),
                  contextText: 'Skala 0.00 – 4.00',
                  progress: c.gpa != null ? (c.gpa! / 4.0).clamp(0.0, 1.0) : null,
                  statusLabel: c.gpa == null
                      ? 'Belum Ada'
                      : c.gpa! < 2.75
                          ? 'Perlu Perhatian'
                          : c.gpa! <= 3.50
                              ? 'Cukup / Baik'
                              : 'Tinggi',
                  statusColor: c.gpa == null
                      ? Colors.grey
                      : c.gpa! < 2.75
                          ? AppTheme.primaryColor
                          : c.gpa! <= 3.50
                              ? AppTheme.secondaryColor
                              : const Color(0xFF15803D),
                ),
                const SizedBox(height: 12),
                IndicatorMetricCard(
                  icon: Icons.event_available_outlined,
                  title: 'Kehadiran (${c.completedSemesters}/4 Semester)',
                  valueText: AppFormatters.formatAttendance(c.attendanceAverage),
                  contextText: 'Syarat minimal umum 75%',
                  progress: c.attendanceAverage != null
                      ? (c.attendanceAverage! / 100.0).clamp(0.0, 1.0)
                      : null,
                  statusLabel: c.attendanceAverage == null
                      ? 'Belum Lengkap'
                      : c.attendanceAverage! < 75.0
                          ? 'Di Bawah Standar'
                          : 'Memenuhi Standar',
                  statusColor: c.attendanceAverage == null
                      ? Colors.grey
                      : c.attendanceAverage! < 75.0
                          ? AppTheme.primaryColor
                          : const Color(0xFF15803D),
                ),
                const SizedBox(height: 12),
                IndicatorMetricCard(
                  icon: Icons.psychology_outlined,
                  title: 'Academic Self-Efficacy (TIASS)',
                  valueText:
                      AppFormatters.formatSelfEfficacy(c.selfEfficacyScore),
                  contextText: 'Skala Likert 1.00 – 4.00',
                  progress: c.selfEfficacyScore != null
                      ? ((c.selfEfficacyScore! - 1.0) / 3.0).clamp(0.0, 1.0)
                      : null,
                  statusLabel: c.selfEfficacyScore == null
                      ? 'Belum Lengkap'
                      : c.selfEfficacyScore! < 2.50
                          ? 'Rendah'
                          : c.selfEfficacyScore! < 3.25
                              ? 'Sedang'
                              : 'Tinggi',
                  statusColor: c.selfEfficacyScore == null
                      ? Colors.grey
                      : c.selfEfficacyScore! < 2.50
                          ? AppTheme.primaryColor
                          : c.selfEfficacyScore! < 3.25
                              ? AppTheme.secondaryColor
                              : const Color(0xFF15803D),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Questions(BuildContext context) {
    final theme = Theme.of(context);
    final questions = ConsultationQuestionCatalog.questions;
    final answeredCount =
        questions.where((q) => _selectedOptions[q.id] != null).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.forum_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ajukan pertanyaan berikut saat berdiskusi dengan mahasiswa. Pertanyaan yang belum dijawab atau dilewati tidak akan dianggap sebagai fakta negatif.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(
                  label: '$answeredCount/${questions.length} Terisi',
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final q in questions) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 12),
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
                      StatusBadge(
                        label: '${q.id} • ${q.topic}',
                        color: theme.colorScheme.primary,
                      ),
                      if (_selectedOptions[q.id] == null)
                        const StatusBadge(
                          label: 'Belum Dijawab',
                          color: AppTheme.secondaryColor,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    q.prompt,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<String>(
                    groupValue: _selectedOptions[q.id] ?? '',
                    onChanged: (val) {
                      setState(() {
                        _selectedOptions[q.id] = val;
                      });
                    },
                    child: Column(
                      children: [
                        for (final opt in q.options)
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            value: opt.code,
                            title: Text(
                              opt.label,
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
        ],
      ],
    );
  }

  Widget _buildStep3ReviewFacts(BuildContext context) {
    final theme = Theme.of(context);
    final academicFacts = _extractAkademikQFacts();
    final consultationFacts = _extractConsultationFacts();
    final kb = DefaultKnowledgeBase.guidedConsultationV2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fakta dari Data AkademikQ (${academicFacts.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                for (final code in academicFacts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.storage_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            kb.findFact(code)?.name ?? code,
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
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fakta dari Jawaban Konsultasi (${consultationFacts.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (consultationFacts.isEmpty)
                  Text(
                    'Tidak ada fakta tambahan dari wawancara (semua pertanyaan dilewati/belum dijawab). Inferensi tetap berjalan menggunakan fakta AkademikQ.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final code in consultationFacts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.record_voice_over_outlined,
                            size: 16,
                            color: AppTheme.secondaryColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              kb.findFact(code)?.name ?? code,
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
      ],
    );
  }

  Widget _buildStep4RunInference(BuildContext context) {
    final theme = Theme.of(context);
    final totalFacts =
        _extractAkademikQFacts().length + _extractConsultationFacts().length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor:
                  theme.colorScheme.primary.withValues(alpha: 0.12),
              child: Icon(
                Icons.psychology_alt_rounded,
                size: 34,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Siap Menjalankan Analisis Forward Chaining',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sebanyak $totalFacts fakta awal siap dievaluasi terhadap 21 aturan IF–THEN pada Knowledge Base v2.0-guided.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _runInference,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Jalankan Analisis Forward Chaining'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep5Results(BuildContext context) {
    final result = _guidedResult;
    final theme = Theme.of(context);
    if (result == null) {
      return const Center(child: Text('Jalankan analisis terlebih dahulu.'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                  label: result.status.label,
                  color: result.status == InferenceStatus.complete
                      ? const Color(0xFF15803D)
                      : AppTheme.secondaryColor,
                ),
                const SizedBox(height: 10),
                Text(
                  'Kesimpulan Sistem Pakar',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  RecommendationPresentationHelper.buildConditionSummary(
                    result,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Rekomendasi Pendampingan Akademik (${result.recommendations.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < result.recommendations.length; i++)
          RecommendationCard(
            resolved: result.recommendations[i],
            priorityRank: i + 1,
            isPrimary: i == 0,
            showAdvisorSteps: true,
            showRuleTrace: true,
          ),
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
              '${result.initialFacts.length} fakta awal • ${result.iterations.length} iterasi • ${result.kbVersion}',
              style: theme.textTheme.bodySmall,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              const Divider(),
              const SizedBox(height: 8),
              InferenceTimeline(
                result: result,
                knowledgeBase: DefaultKnowledgeBase.guidedConsultationV2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep6Save(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Column(
            children: [
              CheckboxListTile(
                value: _saveAnalysisSnapshot,
                onChanged: (v) =>
                    setState(() => _saveAnalysisSnapshot = v ?? true),
                title: const Text('Simpan Snapshot Analisis Sistem'),
                subtitle: Text(
                  'Menyimpan fakta gabungan, aturan terpicu, dan rekomendasi (${_guidedResult?.kbVersion ?? "v2.0-guided"}).',
                ),
              ),
              const Divider(height: 1),
              CheckboxListTile(
                value: _saveConsultationRecord,
                onChanged: (v) =>
                    setState(() => _saveConsultationRecord = v ?? true),
                title: const Text('Simpan Catatan Konsultasi Dosen PA'),
                subtitle: const Text(
                  'Menyimpan ringkasan diskusi nyata, kesepakatan tindak lanjut, dan status konsultasi.',
                ),
              ),
            ],
          ),
        ),
        if (_saveConsultationRecord) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Detail Catatan Konsultasi PA',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _advisorController,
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
                      AppFormatters.formatDateTime(_consultationDate),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _consultationDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() => _consultationDate = picked);
                      }
                    },
                  ),
                  DropdownButtonFormField<ConsultationFollowUpStatus>(
                    initialValue: _followUpStatus,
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
                      if (v != null) setState(() => _followUpStatus = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Ringkasan Diskusi Konsultasi *',
                      hintText:
                          'Tuliskan hasil diskusi bersama mahasiswa...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _agreedActionsController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Kesepakatan Tindak Lanjut',
                      hintText:
                          'Contoh: Mahasiswa mengikuti asistensi mingguan & evaluasi sebelum UTS',
                    ),
                  ),
                  const SizedBox(height: 6),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_repeat_outlined),
                    title: const Text('Jadwal Konsultasi Berikutnya (Opsional)'),
                    subtitle: Text(
                      _nextConsultationDate == null
                          ? 'Belum dijadwalkan'
                          : AppFormatters.formatDateTime(
                              _nextConsultationDate!,
                            ),
                    ),
                    trailing: _nextConsultationDate != null
                        ? IconButton(
                            onPressed: () =>
                                setState(() => _nextConsultationDate = null),
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _nextConsultationDate ??
                            DateTime.now().add(const Duration(days: 14)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() => _nextConsultationDate = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving
                      ? null
                      : () => setState(() => _currentStep--),
                  child: const Text('Sebelumnya'),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _currentStep == 3
                  ? const SizedBox.shrink()
                  : _currentStep == 5
                      ? FilledButton.icon(
                          onPressed: (_isSaving ||
                                  (!_saveAnalysisSnapshot &&
                                      !_saveConsultationRecord))
                              ? null
                              : _saveResults,
                          icon: _isSaving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: const Text('Simpan & Selesai'),
                        )
                      : FilledButton(
                          onPressed: () => setState(() => _currentStep++),
                          child: Text(
                            _currentStep == 4 ? 'Lanjut ke Simpan' : 'Lanjut',
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
