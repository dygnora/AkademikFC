import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_provider.dart';
import '../../../repositories/knowledge_base_repository.dart';
import '../../../services/auth_service.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../knowledge_base/screens/knowledge_base_screen.dart';
import 'instrument_reference_screen.dart';

/// Settings and advanced expert-system audit entry point for PA / Admin users.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final profileAsync = ref.watch(currentProfileProvider);
    final kbAsync = ref.watch(knowledgeBaseProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: profileAsync.when(
                  loading: () => const Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('Memuat profil petugas...'),
                    ],
                  ),
                  error: (_, _) => const Text('Profil tidak dapat dimuat.'),
                  data: (profile) => Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.12),
                        child: Icon(
                          Icons.person_outline,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?.fullName ?? 'Dosen PA / Admin',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            StatusBadge(
                              label: profile?.isAdmin == true
                                  ? 'Administrator'
                                  : 'Dosen PA / Pewawancara',
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tampilan',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                secondary: Icon(
                  isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                ),
                title: const Text('Mode Gelap (Night Mode)'),
                subtitle: Text(
                  isDark
                      ? 'Tampilan gelap aktif untuk kenyamanan mata'
                      : 'Tampilan terang aktif',
                ),
                value: isDark,
                onChanged: (_) =>
                    ref.read(themeModeProvider.notifier).toggle(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pengaturan Lanjutan (Riset & Audit)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.rule_folder_outlined,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: const Text('Administrasi Knowledge Base Forward Chaining'),
                subtitle: Text(
                  'Versi ${kbAsync.value?.version ?? "v1.0"} • ${kbAsync.value?.source.label ?? "Fallback Lokal"} • ${kbAsync.value?.rules.length ?? 16} Aturan',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const KnowledgeBaseScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.quiz_outlined,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: const Text('Referensi Pertanyaan Self-Efficacy'),
                subtitle: const Text(
                  'Daftar butir kuesioner, dimensi TIASS, dan skala skor dari Supabase',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const InstrumentReferenceScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ExpansionTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.menu_book_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                title: const Text('Dasar Rujukan Akademik'),
                subtitle: const Text(
                  'Landasan metodologi Forward Chaining, indikator, & rekomendasi PA',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  const Divider(),
                  const SizedBox(height: 6),
                  Text(
                    '• Sistem Pakar Forward Chaining (Data-Driven Reasoning): penalaran bergerak dari fakta awal yang tervalidasi (IPK, kehadiran 4 semester, dan skor total Academic Self-Efficacy) menuju fakta turunan dan rekomendasi pendampingan dengan jejak iterasi yang dapat diaudit.\n\n'
                    '• Social Cognitive Theory (Bandura) & Adaptasi TIASS (Darmayanti et al., 2024): efikasi diri akademik memengaruhi ketekunan belajar dan dapat diperkuat melalui bimbingan bertahap serta umpan balik konstruktif.\n\n'
                    '• Regulasi Kehadiran & Capaian Studi: batas minimal kehadiran 75% dan rentang predikat IPK Pendidikan Tinggi (SN-Dikti) digunakan sebagai acuan awal penentuan kebutuhan pendampingan akademik tanpa melabeli atau mendiagnosis psikologis mahasiswa.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => ref.read(authServiceProvider).signOut(),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(
                  color: theme.colorScheme.error.withValues(alpha: 0.45),
                ),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Keluar dari Akun'),
            ),
          ],
        ),
      ),
    );
  }
}
