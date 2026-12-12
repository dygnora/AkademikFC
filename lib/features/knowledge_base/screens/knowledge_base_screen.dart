import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/expert_system/fact_threshold_config.dart';
import '../../../domain/expert_system/fc_models.dart';
import '../../../repositories/knowledge_base_repository.dart';
import '../../../shared/widgets/status_badge.dart';

class KnowledgeBaseScreen extends ConsumerWidget {
  const KnowledgeBaseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kbAsync = ref.watch(knowledgeBaseProvider);
    final theme = Theme.of(context);
    const thresholds = FactThresholdConfig.simulationDraft;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administrasi Knowledge Base'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppTheme.amberHighlight,
            tabs: [
              Tab(text: 'Katalog Fakta'),
              Tab(text: 'Aturan IF–THEN'),
              Tab(text: 'Rekomendasi'),
            ],
          ),
        ),
        body: kbAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (kb) {
            final isRemote = kb.source == KnowledgeBaseSource.supabase;

            return TabBarView(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    StatusBadge(
                                      label: 'Versi ${kb.version}',
                                      color: theme.colorScheme.primary,
                                    ),
                                    StatusBadge(
                                      label: kb.source.label,
                                      color: isRemote
                                          ? const Color(0xFF15803D)
                                          : AppTheme.secondaryColor,
                                    ),
                                    StatusBadge(
                                      label:
                                          '${kb.facts.length} Fakta • ${kb.rules.length} Aturan • ${kb.recommendations.length} Rekomendasi',
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  kb.validationNote,
                                  style: theme.textTheme.bodySmall,
                                ),
                                if (!isRemote) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Catatan: Aturan aktif saat ini dimuat dari fallback lokal karena tabel aturan (fc_rules) di Supabase belum terisi.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppTheme.secondaryColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const Divider(height: 22),
                                Text(
                                  'Ambang Konversi Fakta Awal',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '• IPK: Perlu Perhatian (< ${thresholds.gpaAttentionMaxExclusive.toStringAsFixed(2)}) • Cukup (2.75–3.50) • Tinggi (> 3.50)',
                                  style: theme.textTheme.bodySmall,
                                ),
                                Text(
                                  '• Kehadiran: Di Bawah Standar (< ${thresholds.attendanceStandardMinInclusive.toStringAsFixed(0)}%) • Memenuhi Standar (≥ 75%)',
                                  style: theme.textTheme.bodySmall,
                                ),
                                Text(
                                  '• Self-Efficacy Total: Rendah (< ${thresholds.selfEfficacyLowMaxExclusive.toStringAsFixed(2)}) • Sedang (2.50–3.24) • Tinggi (≥ 3.25)',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final fact in kb.facts)
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(
                                '${fact.code} — ${fact.name}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                '${fact.description}${fact.evidenceNote != null ? "\nDasar: ${fact.evidenceNote}" : ""}',
                              ),
                              trailing: StatusBadge(
                                label: fact.type.label,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: kb.rules.length,
                      itemBuilder: (context, index) {
                        final rule = kb.rules[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${rule.code}: ${rule.name}',
                                        style:
                                            theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    StatusBadge(
                                      label: rule.validationStatus,
                                      color: rule.validationStatus ==
                                              'VALIDATED'
                                          ? const Color(0xFF15803D)
                                          : AppTheme.secondaryColor,
                                    ),
                                    const SizedBox(width: 6),
                                    StatusBadge(
                                      label:
                                          rule.isActive ? 'Aktif' : 'Nonaktif',
                                      color: rule.isActive
                                          ? theme.colorScheme.primary
                                          : Colors.grey,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'IF (Kondisi):',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: rule.conditions
                                      .map(
                                        (c) => Chip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text(
                                            c,
                                            style:
                                                const TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'THEN (Kesimpulan): ${rule.conclusions.join(", ")}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rule.description,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: kb.recommendations.length,
                      itemBuilder: (context, index) {
                        final rec = kb.recommendations[index];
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
                                        '${rec.code} — ${rec.title}',
                                        style:
                                            theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    StatusBadge(
                                      label: 'Urutan ${rec.priorityOrder}',
                                      color: AppTheme.secondaryColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Kategori: ${rec.category} • Pemicu: ${rec.triggerFactCode}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(rec.description),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
