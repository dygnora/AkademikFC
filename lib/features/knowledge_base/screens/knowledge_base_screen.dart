import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/expert_system/fact_threshold_config.dart';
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
          title: const Text('Audit Knowledge Base'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppTheme.amberHighlight,
            tabs: [
              Tab(text: 'Fakta & Ambang'),
              Tab(text: 'Aturan IF–THEN'),
              Tab(text: 'Rekomendasi'),
            ],
          ),
        ),
        body: kbAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (kb) {
            return TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusBadge(
                              label: 'Versi: ${kb.version}',
                              color: AppTheme.secondaryColor,
                            ),
                            const SizedBox(height: 8),
                            Text(kb.validationNote),
                            const Divider(height: 20),
                            const Text(
                              'Ambang Konversi Fakta Awal (Operasional Draft):',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '• IPK Perlu Perhatian: < ${thresholds.gpaAttentionMaxExclusive.toStringAsFixed(2)} | Cukup: 2.75–3.50 | Tinggi: > 3.50',
                            ),
                            Text(
                              '• Kehadiran Di Bawah Standar: < ${thresholds.attendanceStandardMinInclusive.toStringAsFixed(0)}% | Memenuhi: >= 75%',
                            ),
                            Text(
                              '• Self-Efficacy Rendah: < ${thresholds.selfEfficacyLowMaxExclusive.toStringAsFixed(2)} | Sedang: 2.50–3.24 | Tinggi: >= 3.25',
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
                            label: fact.type.dbValue,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                  ],
                ),
                ListView.builder(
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${rule.code}: ${rule.name}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                StatusBadge(
                                  label: rule.validationStatus,
                                  color: AppTheme.secondaryColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'IF ${rule.conditions.join(" AND ")}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            Text(
                              'THEN ${rule.conclusions.join(", ")}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.primaryColor,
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
                ListView.builder(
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
                            Text(
                              '${rec.code} — ${rec.title}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Trigger: ${rec.triggerFactCode} • Urutan: ${rec.priorityOrder}',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            Text(rec.description),
                          ],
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
