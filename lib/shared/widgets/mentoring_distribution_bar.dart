import 'package:flutter/material.dart';

/// Proportional horizontal segmented bar showing Forward Chaining mentoring
/// recommendation distribution across eligible students.
class MentoringDistributionBar extends StatelessWidget {
  const MentoringDistributionBar({
    super.key,
    required this.priorityEvalCount,
    required this.focusedSupportCount,
    required this.maintenanceCount,
  });

  final int priorityEvalCount;
  final int focusedSupportCount;
  final int maintenanceCount;

  @override
  Widget build(BuildContext context) {
    final total = priorityEvalCount + focusedSupportCount + maintenanceCount;
    final theme = Theme.of(context);

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Sebaran Rekomendasi ($total Mahasiswa Siap Analisis)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Evaluasi/Terpadu • Terarah • Pemeliharaan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    if (priorityEvalCount > 0)
                      Flexible(
                        flex: priorityEvalCount,
                        child: Container(color: const Color(0xFFDC2626)),
                      ),
                    if (focusedSupportCount > 0)
                      Flexible(
                        flex: focusedSupportCount,
                        child: Container(color: const Color(0xFFD97706)),
                      ),
                    if (maintenanceCount > 0)
                      Flexible(
                        flex: maintenanceCount,
                        child: Container(color: const Color(0xFF15803D)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _LegendItem(
                  color: const Color(0xFFDC2626),
                  label: 'Evaluasi / Terpadu: $priorityEvalCount',
                ),
                _LegendItem(
                  color: const Color(0xFFD97706),
                  label: 'Dukungan Terarah: $focusedSupportCount',
                ),
                _LegendItem(
                  color: const Color(0xFF15803D),
                  label: 'Pemeliharaan: $maintenanceCount',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
