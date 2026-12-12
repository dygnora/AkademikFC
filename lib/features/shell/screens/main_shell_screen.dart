import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../services/auth_service.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../history/screens/history_screen.dart';
import '../../settings/screens/settings_screen.dart';

/// Authenticated shell for Academic Advisors (PA) & Admins with 3-tab NavigationBar.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _selectedIndex = 0;

  static const _subtitles = [
    'Monitoring Rekomendasi Pendampingan',
    'Riwayat Analisis & Konsultasi PA',
    'Pengaturan & Audit Knowledge Base',
  ];

  Future<void> _refreshDashboard() async {
    ref.invalidate(currentProfileProvider);
    ref.invalidate(candidatesProvider);
    try {
      await ref.read(candidatesProvider.future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data mahasiswa diperbarui.'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat ulang: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final analyses = ref.watch(analysisHistoryProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                size: 20,
                color: AppTheme.amberHighlight,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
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
                  Text(
                    _subtitles[_selectedIndex],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              tooltip: 'Muat ulang data',
              onPressed: _refreshDashboard,
              icon: const Icon(Icons.refresh),
            ),
          if (_selectedIndex == 1 && analyses.isNotEmpty)
            IconButton(
              tooltip: 'Hapus semua riwayat lokal',
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus Riwayat Lokal?'),
                    content: const Text(
                      'Seluruh snapshot analisis dan catatan lokal yang tersimpan di perangkat ini akan dihapus.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref
                      .read(analysisHistoryRepositoryProvider)
                      .clearAllLocal();
                  ref.invalidate(analysisHistoryProvider);
                  ref.invalidate(consultationRecordsProvider);
                }
              },
              icon: const Icon(Icons.delete_outline),
            ),
          IconButton(
            tooltip: isDark ? 'Mode Terang (Day)' : 'Mode Gelap (Night)',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          DashboardView(),
          HistoryView(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Monitoring',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: analyses.isNotEmpty,
              label: Text('${analyses.length}'),
              child: const Icon(Icons.history_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: analyses.isNotEmpty,
              label: Text('${analyses.length}'),
              child: const Icon(Icons.history_rounded),
            ),
            label: 'Riwayat',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
