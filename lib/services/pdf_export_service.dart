import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../domain/expert_system/recommendation_presentation.dart';
import '../models/analysis_history_item.dart';
import '../models/consultation_record.dart';
import '../models/respondent_fc_candidate.dart';

/// Generates official AkademikFC PDF reports for three independent purposes:
/// 1. Academic Analysis Report (snapshot or active evaluation)
/// 2. Academic Consultation Report (single selected session)
/// 3. Academic Mentoring History Report (chronological analysis + PA consultations)
class PdfExportService {
  const PdfExportService();

  static const _crimson = PdfColor.fromInt(0xFF991B1B);
  static const _amber = PdfColor.fromInt(0xFFD97706);
  static const _slate = PdfColor.fromInt(0xFF475569);
  static const _border = PdfColor.fromInt(0xFFE2E8F0);
  static const _bgTint = PdfColor.fromInt(0xFFFCF8F8);

  static String _safe(String text) {
    return text
        .replaceAll('•', '-')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('≥', '>=')
        .replaceAll('≤', '<=')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"');
  }

  static String _fmtDateTime(DateTime dt) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());
  }

  static String _fmtDate(DateTime dt) {
    return DateFormat('dd MMM yyyy').format(dt.toLocal());
  }

  /// Generates **Report A: Laporan Analisis Akademik** strictly from either
  /// a saved [snapshot] OR an active [activeCandidate] (never mixing both).
  Future<Uint8List> buildAnalysisReportPdf({
    AnalysisHistoryItem? snapshot,
    RespondentFcCandidate? activeCandidate,
    required String createdByName,
    bool includeTechnicalAppendix = false,
    DateTime? generatedAt,
  }) async {
    assert(
      snapshot != null || activeCandidate != null,
      'Either snapshot or activeCandidate must be provided.',
    );

    final printTime = generatedAt ?? DateTime.now();
    final doc = pw.Document(
      title: 'Laporan Analisis Akademik - AkademikFC',
      author: _safe(createdByName),
    );

    final isSnapshot = snapshot != null;
    final fullName = isSnapshot ? snapshot.fullName : activeCandidate!.fullName;
    final nim = isSnapshot ? snapshot.nim : activeCandidate!.nim;
    final respondentCode =
        isSnapshot ? snapshot.respondentCode : activeCandidate!.respondentCode;
    final studyProgram =
        isSnapshot ? snapshot.studyProgramName : activeCandidate!.studyProgramName;
    final concentration = isSnapshot
        ? (snapshot.concentrationName ?? 'Data belum tersedia')
        : activeCandidate!.concentrationName;
    final cohortYear = isSnapshot
        ? (snapshot.cohortYear?.toString() ?? 'Data belum tersedia')
        : '${activeCandidate!.cohortYear}';
    final classType = isSnapshot
        ? (snapshot.classType ?? 'Data belum tersedia')
        : activeCandidate!.classType.dbValue;

    final double? gpa = isSnapshot ? snapshot.gpa : activeCandidate!.gpa;
    final double? attendance = isSnapshot
        ? snapshot.attendanceAverage
        : activeCandidate!.attendanceAverage;
    final double? selfEfficacy = isSnapshot
        ? snapshot.selfEfficacyScore
        : activeCandidate!.selfEfficacyScore;

    final kbVersion = isSnapshot
        ? snapshot.kbVersion
        : (activeCandidate!.fcResult?.kbVersion ?? 'v1.0');
    final analyzedAt = isSnapshot ? snapshot.analyzedAt : printTime;
    final snapshotId = isSnapshot ? snapshot.id : 'ANALISIS-AKTIF-SAAT-INI';
    final statusLabel = isSnapshot
        ? snapshot.resultStatus.label
        : activeCandidate!.effectiveStatus.label;

    final String conclusionText;
    final List<SavedRecommendationSnapshot> recommendations;
    final List<String> legacyTitles;
    final List<String> initialFacts;
    final List<String> derivedFacts;
    final List<String> firedRules;
    final List<SavedIterationSnapshot> iterations;

    if (isSnapshot) {
      conclusionText = snapshot.conditionSummary ??
          'Snapshot analisis (${snapshot.kbVersion}) berstatus: ${snapshot.resultStatus.label}.';
      recommendations = snapshot.recommendationDetails;
      legacyTitles = snapshot.recommendationTitles;
      initialFacts = snapshot.initialFacts;
      derivedFacts = snapshot.derivedFacts;
      firedRules = snapshot.firedRuleCodes;
      iterations = snapshot.iterationsSnapshot;
    } else {
      final fc = activeCandidate!.fcResult;
      conclusionText = fc != null
          ? RecommendationPresentationHelper.buildConditionSummary(fc)
          : 'Data akademik belum lengkap untuk menjalankan analisis.';
      recommendations = fc == null
          ? const []
          : fc.recommendations.map((resolved) {
              final guidance =
                  RecommendationPresentationHelper.guidanceFor(resolved);
              return SavedRecommendationSnapshot(
                code: resolved.recommendation.code,
                title: resolved.recommendation.title,
                category: resolved.recommendation.category,
                whyAppears: guidance.whyAppears,
                advisorSteps: guidance.advisorSteps,
                studentSteps: guidance.studentSteps,
                triggeredByRuleCodes: resolved.triggeredByRuleCodes,
              );
            }).toList();
      legacyTitles = const [];
      initialFacts = fc?.initialFacts ?? const [];
      derivedFacts = fc?.derivedFacts ?? const [];
      firedRules = fc?.firedRuleCodes ?? const [];
      iterations = fc == null
          ? const []
          : fc.iterations
              .map(
                (it) => SavedIterationSnapshot(
                  iterationNumber: it.iterationNumber,
                  firedRuleCode: it.firedRuleCode,
                  firedRuleName: it.firedRuleName,
                  matchedConditions: it.matchedConditions,
                  producedFacts: it.producedFacts,
                ),
              )
              .toList();
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (ctx) => _buildPageHeader(
          title: 'LAPORAN ANALISIS AKADEMIK',
          subtitle: 'Sistem Pakar Rekomendasi Pendampingan (Forward Chaining)',
        ),
        footer: (ctx) => _buildPageFooter(
          context: ctx,
          generatedAt: printTime,
          createdBy: createdByName,
        ),
        build: (ctx) => [
          _buildMetadataBox([
            ['ID Snapshot / Referensi', snapshotId],
            ['Tanggal Analisis', _fmtDateTime(analyzedAt)],
            ['Tanggal Cetak Laporan', _fmtDateTime(printTime)],
            ['Versi Knowledge Base', kbVersion],
            ['Status Hasil Inferensi', statusLabel],
            ['Dibuat Oleh', createdByName],
          ]),
          pw.SizedBox(height: 12),
          _sectionTitle('1. Identitas Mahasiswa'),
          _buildKeyValueTable([
            ['Nama Lengkap', fullName],
            ['NIM', nim],
            ['Kode Responden', respondentCode],
            ['Program Studi', studyProgram],
            ['Konsentrasi', concentration],
            ['Angkatan / Kelas', '$cohortYear / $classType'],
          ]),
          pw.SizedBox(height: 12),
          _sectionTitle('2. Indikator Akademik (Sumber: AkademikQ)'),
          _buildIndicatorTable(
            gpa: gpa,
            attendance: attendance,
            selfEfficacy: selfEfficacy,
          ),
          pw.SizedBox(height: 12),
          _sectionTitle('3. Kesimpulan Sistem Pakar'),
          _infoBox(_safe(conclusionText)),
          pw.SizedBox(height: 12),
          _sectionTitle('4. Rekomendasi Pendampingan Akademik'),
          if (recommendations.isNotEmpty)
            for (var i = 0; i < recommendations.length; i++)
              _buildRecommendationBlock(i + 1, recommendations[i])
          else if (legacyTitles.isNotEmpty) ...[
            _infoBox(
              'Snapshot ini disimpan pada versi riwayat sebelumnya yang hanya menyimpan judul rekomendasi. Detail alasan dan langkah tindak lanjut tidak tersimpan pada snapshot ini.',
            ),
            pw.SizedBox(height: 6),
            for (var i = 0; i < legacyTitles.length; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  _safe('${i + 1}. ${legacyTitles[i]}'),
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
          ] else
            _infoBox(
              'Tidak ada rekomendasi yang dihasilkan untuk kombinasi kondisi akademik pada analisis ini.',
            ),
          if (includeTechnicalAppendix) ...[
            pw.SizedBox(height: 16),
            _sectionTitle('Lampiran Teknis: Jejak Inferensi Forward Chaining'),
            _buildKeyValueTable([
              [
                'Fakta Awal',
                initialFacts.isEmpty ? 'Tidak ada' : initialFacts.join(', '),
              ],
              [
                'Fakta Turunan',
                derivedFacts.isEmpty ? 'Tidak ada' : derivedFacts.join(', '),
              ],
              [
                'Aturan Terpicu',
                firedRules.isEmpty ? 'Tidak ada' : firedRules.join(', '),
              ],
            ]),
            pw.SizedBox(height: 8),
            if (iterations.isEmpty)
              _infoBox(
                isSnapshot
                    ? 'Detail iterasi langkah demi langkah tidak tersimpan pada snapshot ini.'
                    : 'Tidak ada iterasi aturan yang dijalankan.',
              )
            else
              for (final it in iterations)
                pw.Wrap(
                  children: [
                    pw.Container(
                      width: double.infinity,
                      margin: const pw.EdgeInsets.only(bottom: 6),
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: _border),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            _safe(
                              'Iterasi ${it.iterationNumber} - ${it.firedRuleCode}: ${it.firedRuleName}',
                            ),
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            _safe('IF: ${it.matchedConditions.join(" AND ")}'),
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                          pw.Text(
                            _safe(
                              'THEN: ${it.producedFacts.isEmpty ? "(sudah ada di Working Memory)" : it.producedFacts.join(", ")}',
                            ),
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
          ],
          pw.SizedBox(height: 14),
          _disclaimerBox(),
        ],
      ),
    );

    return doc.save();
  }

  /// Generates **Report B: Laporan Konsultasi Akademik** representing strictly
  /// one selected [record].
  Future<Uint8List> buildConsultationReportPdf({
    required RespondentFcCandidate student,
    required ConsultationRecord record,
    required String createdByName,
    DateTime? generatedAt,
  }) async {
    final printTime = generatedAt ?? DateTime.now();
    final doc = pw.Document(
      title: 'Laporan Konsultasi Akademik - AkademikFC',
      author: _safe(createdByName),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (ctx) => _buildPageHeader(
          title: 'LAPORAN KONSULTASI AKADEMIK',
          subtitle: 'Dokumentasi Sesi Bimbingan Mahasiswa & Dosen PA',
        ),
        footer: (ctx) => _buildPageFooter(
          context: ctx,
          generatedAt: printTime,
          createdBy: createdByName,
        ),
        build: (ctx) => [
          _buildMetadataBox([
            ['ID Catatan Konsultasi', record.id],
            ['Tanggal Konsultasi', _fmtDateTime(record.consultationDate)],
            ['Tanggal Cetak Laporan', _fmtDateTime(printTime)],
            ['Dosen PA Pembimbing', record.advisorName],
            ['Status Tindak Lanjut', record.followUpStatus.label],
            ['Dicetak Oleh', createdByName],
          ]),
          pw.SizedBox(height: 12),
          _sectionTitle('1. Identitas Mahasiswa'),
          _buildKeyValueTable([
            ['Nama Lengkap', student.fullName],
            ['NIM', student.nim],
            ['Kode Responden', student.respondentCode],
            ['Program Studi', student.studyProgramName],
            ['Konsentrasi', student.concentrationName],
            ['Angkatan / Kelas', student.cohortYear <= 0 ? 'Data belum tersedia' : '${student.cohortYear} / ${student.classType.dbValue}'],
          ]),
          pw.SizedBox(height: 12),
          _sectionTitle('2. Ringkasan Diskusi Konsultasi'),
          _infoBox(
            record.notes.trim().isEmpty
                ? 'Data belum tersedia'
                : _safe(record.notes),
          ),
          pw.SizedBox(height: 12),
          _sectionTitle('3. Kesepakatan & Rencana Tindak Lanjut'),
          _buildKeyValueTable([
            [
              'Kesepakatan Tindak Lanjut',
              record.agreedActions.trim().isEmpty
                  ? 'Belum dicatat'
                  : record.agreedActions,
            ],
            ['Status Konsultasi', record.followUpStatus.label],
            [
              'Jadwal Konsultasi Berikutnya',
              record.nextConsultationDate != null
                  ? _fmtDate(record.nextConsultationDate!)
                  : 'Belum dijadwalkan',
            ],
          ]),
          pw.SizedBox(height: 20),
          _sectionTitle('4. Ruang Pengesahan Manual'),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _signatureBox(
                roleLabel: 'Mahasiswa',
                nameHint: student.fullName,
              ),
              _signatureBox(
                roleLabel: 'Dosen Pembimbing Akademik',
                nameHint: record.advisorName,
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          _disclaimerBox(),
        ],
      ),
    );

    return doc.save();
  }

  /// Generates **Report C: Laporan Riwayat Pendampingan Akademik** combining
  /// automated [analyses] and actual [consultations] in two separate sections.
  Future<Uint8List> buildMentoringHistoryReportPdf({
    required RespondentFcCandidate student,
    required List<AnalysisHistoryItem> analyses,
    required List<ConsultationRecord> consultations,
    required String createdByName,
    DateTime? generatedAt,
  }) async {
    final printTime = generatedAt ?? DateTime.now();
    final doc = pw.Document(
      title: 'Laporan Riwayat Pendampingan Akademik - AkademikFC',
      author: _safe(createdByName),
    );

    final sortedAnalyses = [...analyses]
      ..sort((a, b) => a.analyzedAt.compareTo(b.analyzedAt));
    final sortedConsultations = [...consultations]
      ..sort((a, b) => a.consultationDate.compareTo(b.consultationDate));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (ctx) => _buildPageHeader(
          title: 'LAPORAN RIWAYAT PENDAMPINGAN AKADEMIK',
          subtitle: 'Rekam Jejak Kronologis Analisis Sistem & Konsultasi PA',
        ),
        footer: (ctx) => _buildPageFooter(
          context: ctx,
          generatedAt: printTime,
          createdBy: createdByName,
        ),
        build: (ctx) => [
          _buildMetadataBox([
            ['ID Responden', student.respondentId],
            ['Tanggal Cetak Laporan', _fmtDateTime(printTime)],
            ['Total Analisis Sistem', '${sortedAnalyses.length} catatan'],
            ['Total Konsultasi PA', '${sortedConsultations.length} sesi'],
            ['Dibuat Oleh', createdByName],
          ]),
          pw.SizedBox(height: 12),
          _sectionTitle('1. Identitas Mahasiswa'),
          _buildKeyValueTable([
            ['Nama Lengkap', student.fullName],
            ['NIM', student.nim],
            ['Program Studi', student.studyProgramName],
            ['Angkatan / Kelas', student.cohortYear <= 0 ? 'Data belum tersedia' : '${student.cohortYear} / ${student.classType.dbValue}'],
          ]),
          pw.SizedBox(height: 14),
          _sectionTitle(
            '2. Riwayat Analisis Otomatis (Sistem Pakar Forward Chaining)',
          ),
          if (sortedAnalyses.isEmpty)
            _infoBox('Belum ada snapshot analisis sistem yang tersimpan.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: _crimson),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              cellPadding: const pw.EdgeInsets.all(6),
              border: pw.TableBorder.all(color: _border),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.0),
                1: const pw.FlexColumnWidth(1.3),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(3.4),
              },
              headers: [
                'Tanggal Analisis',
                'Versi KB',
                'Indikator Snapshot',
                'Status & Rekomendasi Utama',
              ],
              data: sortedAnalyses.map((a) {
                final recText = a.recommendationTitles.isEmpty
                    ? '-'
                    : a.recommendationTitles.join('; ');
                return [
                  _safe(_fmtDateTime(a.analyzedAt)),
                  _safe(a.kbVersion),
                  _safe(
                    'IPK ${a.gpa.toStringAsFixed(2)}, Hadir ${a.attendanceAverage.toStringAsFixed(1)}%, SE ${a.selfEfficacyScore.toStringAsFixed(2)}',
                  ),
                  _safe('${a.resultStatus.label}: $recText'),
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          _sectionTitle(
            '3. Riwayat Konsultasi Nyata (Tindak Lanjut Dosen PA)',
          ),
          if (sortedConsultations.isEmpty)
            _infoBox('Belum ada catatan konsultasi Dosen PA yang tersimpan.')
          else
            for (var i = 0; i < sortedConsultations.length; i++)
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _border),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          _safe(
                            'Sesi ${i + 1} - ${_fmtDateTime(sortedConsultations[i].consultationDate)}',
                          ),
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: _crimson,
                          ),
                        ),
                        pw.Text(
                          _safe(
                            'Status: ${sortedConsultations[i].followUpStatus.label}',
                          ),
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _safe('Dosen PA: ${sortedConsultations[i].advisorName}'),
                      style: const pw.TextStyle(fontSize: 8.5, color: _slate),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _safe('Ringkasan: ${sortedConsultations[i].notes}'),
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    if (sortedConsultations[i].agreedActions.trim().isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 3),
                        child: pw.Text(
                          _safe(
                            'Kesepakatan: ${sortedConsultations[i].agreedActions}',
                          ),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    if (sortedConsultations[i].nextConsultationDate != null)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 2),
                        child: pw.Text(
                          _safe(
                            'Jadwal berikutnya: ${_fmtDate(sortedConsultations[i].nextConsultationDate!)}',
                          ),
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: _slate,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          pw.SizedBox(height: 12),
          _disclaimerBox(),
        ],
      ),
    );

    return doc.save();
  }

  /// Saves PDF bytes to temporary storage (or passes bytes on Web) and opens
  /// the platform share sheet.
  Future<void> sharePdfBytes({
    required Uint8List bytes,
    required String fileName,
    required String subject,
  }) async {
    if (kIsWeb) {
      final xFile = XFile.fromData(
        bytes,
        mimeType: 'application/pdf',
        name: fileName,
      );
      await SharePlus.instance.share(
        ShareParams(files: [xFile], subject: _safe(subject)),
      );
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf', name: fileName)],
        subject: _safe(subject),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Shared PDF Layout Helpers
  // ---------------------------------------------------------------------------

  static pw.Widget _buildPageHeader({
    required String title,
    required String subtitle,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _crimson, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                _safe(title),
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: _crimson,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                _safe(subtitle),
                style: const pw.TextStyle(fontSize: 9, color: _slate),
              ),
            ],
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: pw.BoxDecoration(
              color: _crimson,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              'AkademikFC',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPageFooter({
    required pw.Context context,
    required DateTime generatedAt,
    required String createdBy,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _safe('AkademikFC | Dicetak ${_fmtDateTime(generatedAt)} oleh $createdBy'),
            style: const pw.TextStyle(fontSize: 8, color: _slate),
          ),
          pw.Text(
            'Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _slate),
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionTitle(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        _safe(text),
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: _crimson,
        ),
      ),
    );
  }

  static pw.Widget _buildMetadataBox(List<List<String>> rows) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _bgTint,
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: [
          for (final row in rows)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 145,
                    child: pw.Text(
                      _safe(row[0]),
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _slate,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      _safe(row[1]),
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _buildKeyValueTable(List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border),
      columnWidths: {
        0: const pw.FlexColumnWidth(2.2),
        1: const pw.FlexColumnWidth(4.5),
      },
      children: rows
          .map(
            (r) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    _safe(r[0]),
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: _slate,
                    ),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    _safe(r[1]),
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  static pw.Widget _buildIndicatorTable({
    required double? gpa,
    required double? attendance,
    required double? selfEfficacy,
  }) {
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _crimson),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.all(6),
      border: pw.TableBorder.all(color: _border),
      headers: ['Indikator Akademik', 'Nilai', 'Skala / Standar Acuan'],
      data: [
        [
          'Indeks Prestasi Kumulatif (IPK)',
          gpa == null ? 'Data belum tersedia' : gpa.toStringAsFixed(2),
          'Skala 0.00 - 4.00',
        ],
        [
          'Rata-rata Kehadiran (4 Semester)',
          attendance == null
              ? 'Data belum tersedia'
              : '${attendance.toStringAsFixed(1)}%',
          'Standar umum minimal 75%',
        ],
        [
          'Academic Self-Efficacy (TIASS)',
          selfEfficacy == null
              ? 'Data belum tersedia'
              : selfEfficacy.toStringAsFixed(2),
          'Skala Likert 1.00 - 4.00',
        ],
      ],
    );
  }

  static pw.Widget _buildRecommendationBlock(
    int index,
    SavedRecommendationSnapshot rec,
  ) {
    return pw.Wrap(
      children: [
        pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(bottom: 10),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _border),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                _safe('$index. ${rec.title} (${rec.category})'),
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _crimson,
                ),
              ),
              if (rec.whyAppears.trim().isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  _safe(rec.whyAppears),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
              if (rec.advisorSteps.isNotEmpty) ...[
                pw.SizedBox(height: 5),
                pw.Text(
                  'Langkah Tindak Lanjut Dosen PA:',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _slate,
                  ),
                ),
                for (final step in rec.advisorSteps)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 8, top: 2),
                    child: pw.Text(
                      _safe('- $step'),
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
              ],
              if (rec.studentSteps.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  'Langkah yang Dapat Dilakukan Mahasiswa:',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _amber,
                  ),
                ),
                for (final step in rec.studentSteps)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 8, top: 2),
                    child: pw.Text(
                      _safe('- $step'),
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _infoBox(String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _bgTint,
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(_safe(text), style: const pw.TextStyle(fontSize: 9.5)),
    );
  }

  static pw.Widget _signatureBox({
    required String roleLabel,
    required String nameHint,
  }) {
    return pw.Container(
      width: 210,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            _safe(roleLabel),
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: _slate,
            ),
          ),
          pw.SizedBox(height: 42),
          pw.Container(
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: _slate)),
            ),
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text(
              _safe(nameHint),
              style: const pw.TextStyle(fontSize: 8.5),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _disclaimerBox() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        'Catatan Etis: Dokumen ini dihasilkan oleh sistem pendukung keputusan AkademikFC berdasarkan data akademik yang tersedia sebagai bahan bimbingan akademik. Laporan ini bukan merupakan diagnosis medis atau psikologis.',
        style: const pw.TextStyle(fontSize: 8, color: _slate),
      ),
    );
  }
}
