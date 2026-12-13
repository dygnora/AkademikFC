import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/analysis_history_item.dart';
import '../../models/consultation_record.dart';
import '../../models/respondent_fc_candidate.dart';
import '../../services/pdf_export_service.dart';

enum PdfReportType {
  analysis,
  consultation,
  mentoringHistory,
}

Future<void> showPdfExportSheet({
  required BuildContext context,
  required RespondentFcCandidate candidate,
  required List<AnalysisHistoryItem> studentAnalyses,
  required List<ConsultationRecord> studentConsultations,
  required String createdByName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _PdfExportSheet(
      candidate: candidate,
      studentAnalyses: studentAnalyses,
      studentConsultations: studentConsultations,
      createdByName: createdByName,
    ),
  );
}

class _PdfExportSheet extends StatefulWidget {
  const _PdfExportSheet({
    required this.candidate,
    required this.studentAnalyses,
    required this.studentConsultations,
    required this.createdByName,
  });

  final RespondentFcCandidate candidate;
  final List<AnalysisHistoryItem> studentAnalyses;
  final List<ConsultationRecord> studentConsultations;
  final String createdByName;

  @override
  State<_PdfExportSheet> createState() => _PdfExportSheetState();
}

class _PdfExportSheetState extends State<_PdfExportSheet> {
  final _pdfService = const PdfExportService();

  late PdfReportType _selectedType;
  AnalysisHistoryItem? _selectedSnapshot; // null means current active evaluation
  ConsultationRecord? _selectedConsultation;
  bool _includeTechnicalAppendix = false;
  bool _isGenerating = false;

  bool get _canExportAnalysis =>
      widget.candidate.isEligible || widget.studentAnalyses.isNotEmpty;
  bool get _canExportConsultation => widget.studentConsultations.isNotEmpty;
  bool get _canExportHistory =>
      widget.studentAnalyses.isNotEmpty ||
      widget.studentConsultations.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_canExportAnalysis) {
      _selectedType = PdfReportType.analysis;
    } else if (_canExportConsultation) {
      _selectedType = PdfReportType.consultation;
    } else {
      _selectedType = PdfReportType.mentoringHistory;
    }

    if (!widget.candidate.isEligible && widget.studentAnalyses.isNotEmpty) {
      _selectedSnapshot = widget.studentAnalyses.first;
    }
    if (widget.studentConsultations.isNotEmpty) {
      _selectedConsultation = widget.studentConsultations.first;
    }
  }

  Future<void> _export() async {
    setState(() => _isGenerating = true);
    try {
      final nim = widget.candidate.nim;
      switch (_selectedType) {
        case PdfReportType.analysis:
          final bytes = await _pdfService.buildAnalysisReportPdf(
            snapshot: _selectedSnapshot,
            activeCandidate:
                _selectedSnapshot == null ? widget.candidate : null,
            createdByName: widget.createdByName,
            includeTechnicalAppendix: _includeTechnicalAppendix,
          );
          await _pdfService.sharePdfBytes(
            bytes: bytes,
            fileName: 'Laporan_Analisis_$nim.pdf',
            subject: 'Laporan Analisis Akademik - ${widget.candidate.fullName}',
          );
        case PdfReportType.consultation:
          final record = _selectedConsultation!;
          final bytes = await _pdfService.buildConsultationReportPdf(
            student: widget.candidate,
            record: record,
            createdByName: widget.createdByName,
          );
          await _pdfService.sharePdfBytes(
            bytes: bytes,
            fileName: 'Laporan_Konsultasi_$nim.pdf',
            subject:
                'Laporan Konsultasi Akademik - ${widget.candidate.fullName}',
          );
        case PdfReportType.mentoringHistory:
          final bytes = await _pdfService.buildMentoringHistoryReportPdf(
            student: widget.candidate,
            analyses: widget.studentAnalyses,
            consultations: widget.studentConsultations,
            createdByName: widget.createdByName,
          );
          await _pdfService.sharePdfBytes(
            bytes: bytes,
            fileName: 'Laporan_Riwayat_Pendampingan_$nim.pdf',
            subject:
                'Laporan Riwayat Pendampingan - ${widget.candidate.fullName}',
          );
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  bool get _isSelectedValid {
    return switch (_selectedType) {
      PdfReportType.analysis => _canExportAnalysis,
      PdfReportType.consultation =>
        _canExportConsultation && _selectedConsultation != null,
      PdfReportType.mentoringHistory => _canExportHistory,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Export Laporan Pendampingan PDF',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.candidate.fullName} (${widget.candidate.nim})',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              _ReportOptionTile(
                selected: _selectedType == PdfReportType.analysis,
                enabled: _canExportAnalysis,
                icon: Icons.analytics_outlined,
                title: '1. Laporan Analisis Akademik',
                subtitle: _canExportAnalysis
                    ? 'Mendokumentasikan hasil evaluasi indikator, kesimpulan, dan rekomendasi.'
                    : 'Data akademik belum lengkap dan belum ada snapshot tersimpan.',
                onTap: _canExportAnalysis
                    ? () => setState(() => _selectedType = PdfReportType.analysis)
                    : null,
              ),
              if (_selectedType == PdfReportType.analysis &&
                  _canExportAnalysis) ...[
                const SizedBox(height: 6),
                if (widget.studentAnalyses.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: DropdownButtonFormField<AnalysisHistoryItem?>(
                      initialValue: _selectedSnapshot,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Sumber Data Analisis',
                        isDense: true,
                      ),
                      items: [
                        if (widget.candidate.isEligible)
                          const DropdownMenuItem<AnalysisHistoryItem?>(
                            value: null,
                            child: Text('Analisis Aktif Saat Ini'),
                          ),
                        ...widget.studentAnalyses.map(
                          (item) => DropdownMenuItem<AnalysisHistoryItem?>(
                            value: item,
                            child: Text(
                              'Snapshot ${AppFormatters.formatDateTime(item.analyzedAt)} (${item.kbVersion})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedSnapshot = v),
                    ),
                  ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: _includeTechnicalAppendix,
                  onChanged: (v) =>
                      setState(() => _includeTechnicalAppendix = v ?? false),
                  title: const Text(
                    'Sertakan Lampiran Teknis Forward Chaining',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _ReportOptionTile(
                selected: _selectedType == PdfReportType.consultation,
                enabled: _canExportConsultation,
                icon: Icons.handshake_outlined,
                title: '2. Laporan Konsultasi Akademik',
                subtitle: _canExportConsultation
                    ? 'Mendokumentasikan 1 sesi konsultasi PA beserta kesepakatan & ruang paraf.'
                    : 'Belum ada catatan konsultasi Dosen PA yang tersimpan.',
                onTap: _canExportConsultation
                    ? () => setState(
                        () => _selectedType = PdfReportType.consultation,
                      )
                    : null,
              ),
              if (_selectedType == PdfReportType.consultation &&
                  _canExportConsultation) ...[
                const SizedBox(height: 6),
                DropdownButtonFormField<ConsultationRecord>(
                  initialValue: _selectedConsultation,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Sesi Konsultasi',
                    isDense: true,
                  ),
                  items: widget.studentConsultations
                      .map(
                        (rec) => DropdownMenuItem<ConsultationRecord>(
                          value: rec,
                          child: Text(
                            '${AppFormatters.formatDateTime(rec.consultationDate)} • ${rec.advisorName} (${rec.followUpStatus.label})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedConsultation = v);
                  },
                ),
              ],
              const SizedBox(height: 8),
              _ReportOptionTile(
                selected: _selectedType == PdfReportType.mentoringHistory,
                enabled: _canExportHistory,
                icon: Icons.history_edu_outlined,
                title: '3. Laporan Riwayat Pendampingan',
                subtitle: _canExportHistory
                    ? 'Rekam jejak kronologis ${widget.studentAnalyses.length} analisis & ${widget.studentConsultations.length} konsultasi PA.'
                    : 'Belum ada riwayat analisis maupun konsultasi tersimpan.',
                onTap: _canExportHistory
                    ? () => setState(
                        () => _selectedType = PdfReportType.mentoringHistory,
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed:
                    (!_isSelectedValid || _isGenerating) ? null : _export,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined),
                label: Text(
                  _isGenerating ? 'Menyiapkan PDF...' : 'Buat & Bagikan PDF',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportOptionTile extends StatelessWidget {
  const _ReportOptionTile({
    required this.selected,
    required this.enabled,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final bool selected;
  final bool enabled;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected && enabled
                ? AppTheme.primaryColor
                : theme.dividerColor.withValues(alpha: 0.35),
            width: selected && enabled ? 1.5 : 1,
          ),
          color: !enabled
              ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)
              : selected
                  ? AppTheme.primaryColor.withValues(alpha: 0.05)
                  : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: !enabled
                  ? Colors.grey
                  : selected
                      ? AppTheme.primaryColor
                      : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: !enabled ? Colors.grey : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            if (selected && enabled)
              const Icon(
                Icons.check_circle,
                color: AppTheme.primaryColor,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
