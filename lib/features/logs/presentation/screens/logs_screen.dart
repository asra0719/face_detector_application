// lib/features/logs/presentation/screens/logs_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/app_providers.dart';
import '../../data/models/access_log_model.dart';

class LogsScreen extends ConsumerWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(accessLogRepositoryProvider);
    final logs = repo.getAll();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Access Logs'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.goNamed('home'),
        ),
        actions: [
          if (logs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.error),
              tooltip: 'Clear All',
              onPressed: () => _confirmClear(context, ref),
            ),
        ],
      ),
      body: logs.isEmpty
          ? const _EmptyState()
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _LogCard(log: logs[i]),
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Clear All Logs?',
            style: TextStyle(color: AppColors.onBackground)),
        content: const Text('This action cannot be undone.',
            style: TextStyle(color: AppColors.onSurfaceMuted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(accessLogRepositoryProvider).clearAll();
    }
  }
}

class _LogCard extends StatelessWidget {
  final AccessLogModel log;
  const _LogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final isGranted = log.accessResult == AccessResult.granted;
    final color = isGranted ? AppColors.accent : AppColors.error;
    final fmt = DateFormat('MMM d, y  HH:mm:ss');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isGranted ? Icons.lock_open_rounded : Icons.lock_rounded,
              color: color, size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.userName,
                  style: const TextStyle(
                    color: AppColors.onBackground,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  fmt.format(log.timestamp.toLocal()),
                  style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 12),
                ),
                if (log.confidence != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Confidence: ${(log.confidence! * 100).toStringAsFixed(0)}%',
                    style: TextStyle(color: color.withOpacity(0.8), fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isGranted ? 'GRANTED' : 'DENIED',
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700,
                  letterSpacing: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded,
              size: 64, color: AppColors.onSurfaceMuted),
          SizedBox(height: 16),
          Text('No access logs yet',
              style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 16)),
          SizedBox(height: 8),
          Text('Logs will appear here after scan attempts',
              style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13)),
        ],
      ),
    );
  }
}
