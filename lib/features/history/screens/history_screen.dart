import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/status_badge.dart';

/// Embedded History tab view inside [MainShellScreen].
class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysesAsync = ref.watch(analysisHistoryProvider);
    final consultationsAsync = ref.watch(consultationRecordsProvider);
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.45),
            child: Row(
              children: [
                Icon(
                  Icons.devices_outlined,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daftar di bawah dibaca dari penyimpanan lokal perangkat ini. Saat menyimpan baru, sistem juga melakukan pengiriman (insert) ke Supabase bila tersedia.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: theme.colorScheme.surface,
            child: TabBar(
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              indicatorColor: theme.colorScheme.primary,
              tabs: const [
                Tab(text: 'Riwayat Analisis Sistem'),
                Tab(text: 'Catatan Konsultasi PA'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                analysesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (items) {
                    if (items.isEmpty) {
                      return const EmptyStateView(
                        icon: Icons.history_outlined,
                        title: 'Belum Ada Riwayat Analisis',
                        subtitle:
                            'Simpan snapshot hasil analisis dari halaman Detail Pendampingan Mahasiswa.',
                      );
                    }
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 840),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${item.fullName} (${item.nim})',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        StatusBadge(
                                          label: 'KB ${item.kbVersion}',
                                          color: AppTheme.secondaryColor,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${AppFormatters.formatDateTime(item.analyzedAt)} • ${item.resultStatus.label}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.recommendationTitles.isEmpty
                                          ? 'Rekomendasi: -'
                                          : 'Rekomendasi: ${item.recommendationTitles.join("; ")}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (item.firedRuleCodes.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Referensi aturan: ${item.firedRuleCodes.join(", ")}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
                consultationsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (records) {
                    if (records.isEmpty) {
                      return const EmptyStateView(
                        icon: Icons.note_alt_outlined,
                        title: 'Belum Ada Catatan Konsultasi PA',
                        subtitle:
                            'Catat tindak lanjut bimbingan nyata Dosen PA dari halaman Detail Pendampingan Mahasiswa.',
                      );
                    }
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 840),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: records.length,
                          itemBuilder: (context, index) {
                            final rec = records[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${rec.studentName} (${rec.nim})',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        StatusBadge(
                                          label: rec.followUpStatus.label,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${AppFormatters.formatDateTime(rec.consultationDate)} • ${rec.advisorName}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(rec.notes),
                                    if (rec.agreedActions.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Kesepakatan: ${rec.agreedActions}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    if (rec.nextConsultationDate != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Jadwal berikutnya: ${AppFormatters.formatDateTime(rec.nextConsultationDate!)}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standalone wrapper when pushed directly via Navigator.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Analisis & Konsultasi'),
      ),
      body: const HistoryView(),
    );
  }
}
