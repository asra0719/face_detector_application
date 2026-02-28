// lib/features/auth/presentation/screens/admin_login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/app_providers.dart';
import '../../data/services/auth_service.dart';

class AdminLoginScreen extends ConsumerStatefulWidget {
  final String destination;
  const AdminLoginScreen({super.key, required this.destination});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final List<String> _pin = [];
  bool _isLoading = false;
  String? _error;
  late AuthService _authService;

  @override
  void initState() {
    super.initState();
    _authService = AuthService(storage: ref.read(secureStorageProvider));
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    final available = await _authService.isBiometricAvailable();
    if (available) {
      final success = await _authService.authenticateWithBiometrics();
      if (success && mounted) _navigate();
    }
  }

  void _onKey(String key) {
    if (_pin.length >= 6 || _isLoading) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin.add(key);
      _error = null;
    });
    if (_pin.length >= 4) _validatePin();
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin.removeLast());
  }

  Future<void> _validatePin() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 300));
    final valid = await _authService.validatePin(_pin.join());
    if (!mounted) return;
    if (valid) {
      _navigate();
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _pin.clear();
        _error = 'Incorrect PIN. Try again.';
        _isLoading = false;
      });
    }
  }

  void _navigate() {
    context.goNamed(widget.destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.onBackground),
          onPressed: () => context.goNamed('home'),
        ),
        title: const Text('Admin Access'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Icon ─────────────────────────────────────────────────────
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.admin_panel_settings_rounded,
                    color: Colors.black, size: 40),
              ),
              const SizedBox(height: 24),
              const Text('Enter Admin PIN',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700,
                      color: AppColors.onBackground, fontFamily: 'Inter')),
              const SizedBox(height: 8),
              const Text('Or use biometric authentication',
                  style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 14)),
              const SizedBox(height: 40),

              // ── PIN Dots ──────────────────────────────────────────────────
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _error != null ? AppColors.error : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (i) {
                    final filled = i < _pin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 14, height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? AppColors.primary : AppColors.onSurfaceMuted.withOpacity(0.3),
                      ),
                    );
                  }),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 13, fontFamily: 'Inter')),
              ],
              const SizedBox(height: 36),

              // ── Number Pad ────────────────────────────────────────────────
              _PinPad(onKey: _onKey, onDelete: _onDelete, onBiometric: _tryBiometric),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinPad extends StatelessWidget {
  final Function(String) onKey;
  final VoidCallback onDelete;
  final VoidCallback onBiometric;
  const _PinPad({required this.onKey, required this.onDelete, required this.onBiometric});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in [['1','2','3'], ['4','5','6'], ['7','8','9']])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.map((k) => _PadButton(label: k, onTap: () => onKey(k))).toList(),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _PadButton(
              icon: Icons.fingerprint_rounded,
              onTap: onBiometric,
              isAction: true,
            ),
            _PadButton(label: '0', onTap: () => onKey('0')),
            _PadButton(
              icon: Icons.backspace_outlined,
              onTap: onDelete,
              isAction: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _PadButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isAction;
  const _PadButton({this.label, this.icon, required this.onTap, this.isAction = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72, height: 72,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isAction ? Colors.transparent : AppColors.surfaceVariant,
          shape: BoxShape.circle,
          border: isAction ? null : Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: label != null
            ? Text(label!,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600,
                    color: AppColors.onBackground, fontFamily: 'Inter'))
            : Icon(icon, color: AppColors.onSurfaceMuted, size: 26),
      ),
    );
  }
}
