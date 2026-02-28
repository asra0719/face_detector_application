// lib/features/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/app_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrolledCount = ref.watch(faceRepositoryProvider).enrolledCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              // ── Header ────────────────────────────────────────────────────
              Row(
                children: [
                  ShaderMask(
                    shaderCallback: (b) => AppColors.primaryGradient.createShader(b),
                    child: const Icon(Icons.face_retouching_natural, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 12),
                  const Text('FaceLock', style: TextStyle(
                    fontFamily: 'Inter', fontSize: 26, fontWeight: FontWeight.w700,
                    color: AppColors.onBackground,
                  )),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                enrolledCount == 0
                    ? 'No faces enrolled yet'
                    : '$enrolledCount face${enrolledCount == 1 ? '' : 's'} enrolled',
                style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 14),
              ),
              const SizedBox(height: 40),

              // ── Scan Button (Primary) ─────────────────────────────────────
              _ScanTile(
                onTap: () => context.goNamed('scan'),
              ),
              const SizedBox(height: 20),

              // ── Admin Actions ─────────────────────────────────────────────
              const Text('Admin', style: TextStyle(
                color: AppColors.onSurfaceMuted, fontSize: 12,
                fontWeight: FontWeight.w600, letterSpacing: 1.2,
              )),
              const SizedBox(height: 12),
              _AdminActionCard(
                icon: Icons.person_add_alt_1_rounded,
                label: 'Enroll New Face',
                subtitle: 'Register an authorized user',
                gradient: AppColors.primaryGradient,
                onTap: () => context.goNamed('admin-login', queryParameters: {'destination': 'enroll'}),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SmallAdminCard(
                      icon: Icons.history_rounded,
                      label: 'Access Logs',
                      onTap: () => context.goNamed('admin-login', queryParameters: {'destination': 'logs'}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SmallAdminCard(
                      icon: Icons.settings_rounded,
                      label: 'Settings',
                      onTap: () => context.goNamed('admin-login', queryParameters: {'destination': 'settings'}),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.3),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20, bottom: -20,
              child: Icon(Icons.face_retouching_natural,
                  size: 160, color: Colors.white.withOpacity(0.1)),
            ),
            const Padding(
              padding: EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.center_focus_strong_rounded, color: Colors.white, size: 36),
                  SizedBox(height: 12),
                  Text('Scan Face to Unlock',
                    style: TextStyle(color: Colors.white, fontSize: 22,
                        fontWeight: FontWeight.w700, fontFamily: 'Inter')),
                  SizedBox(height: 4),
                  Text('Tap to start face recognition',
                    style: TextStyle(color: Colors.white70, fontSize: 14, fontFamily: 'Inter')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Gradient gradient;
  final VoidCallback onTap;

  const _AdminActionCard({
    required this.icon, required this.label, required this.subtitle,
    required this.gradient, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                gradient: gradient, borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.black, size: 24),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(
                    color: AppColors.onBackground, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13)),
              ],
            ),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

class _SmallAdminCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SmallAdminCard({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(
                color: AppColors.onBackground, fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
