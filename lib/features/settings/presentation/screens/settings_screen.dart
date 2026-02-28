// lib/features/settings/presentation/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _esp32IpCtrl = TextEditingController();
  final _mqttBrokerCtrl = TextEditingController();
  final _mqttUserCtrl = TextEditingController();
  final _mqttPassCtrl = TextEditingController();
  final _oldPinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();

  bool _useMqtt = false;
  bool _obscurePass = true;
  bool _isSaving = false;
  String? _saveMessage;
  bool _saveError = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final storage = ref.read(secureStorageProvider);
    _esp32IpCtrl.text = await storage.getEsp32Ip();
    _mqttBrokerCtrl.text = await storage.getMqttBroker();
    _mqttUserCtrl.text = await storage.getMqttUser() ?? '';
    _mqttPassCtrl.text = await storage.getMqttPass() ?? '';
    _useMqtt = await storage.getUseMqtt();
    if (mounted) setState(() {});
  }

  Future<void> _saveSettings() async {
    setState(() { _isSaving = true; _saveMessage = null; });
    try {
      final storage = ref.read(secureStorageProvider);
      await storage.setEsp32Ip(_esp32IpCtrl.text.trim());
      await storage.setMqttBroker(_mqttBrokerCtrl.text.trim());
      await storage.setMqttUser(_mqttUserCtrl.text.trim());
      await storage.setMqttPass(_mqttPassCtrl.text.trim());
      await storage.setUseMqtt(_useMqtt);
      setState(() {
        _saveMessage = 'Settings saved successfully!';
        _saveError = false;
      });
    } catch (e) {
      setState(() { _saveMessage = 'Failed to save: $e'; _saveError = true; });
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _changePin() async {
    final old = _oldPinCtrl.text.trim();
    final newPin = _newPinCtrl.text.trim();
    if (old.isEmpty || newPin.isEmpty) {
      _showSnack('Enter both current and new PIN', error: true);
      return;
    }
    if (newPin.length < 4) {
      _showSnack('PIN must be at least 4 digits', error: true);
      return;
    }
    final storage = ref.read(secureStorageProvider);
    final valid = await storage.validatePin(old);
    if (!valid) {
      _showSnack('Current PIN is incorrect', error: true);
      return;
    }
    await storage.setAdminPin(newPin);
    _oldPinCtrl.clear();
    _newPinCtrl.clear();
    _showSnack('PIN changed successfully!');
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.error : AppColors.accent,
    ));
  }

  @override
  void dispose() {
    for (final c in [_esp32IpCtrl, _mqttBrokerCtrl, _mqttUserCtrl,
      _mqttPassCtrl, _oldPinCtrl, _newPinCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.goNamed('home'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Connection Mode ──────────────────────────────────────────
            _SectionHeader(icon: Icons.wifi_rounded, title: 'Communication Mode'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SwitchListTile(
                value: _useMqtt,
                onChanged: (v) => setState(() => _useMqtt = v),
                activeColor: AppColors.primary,
                title: Text(
                  _useMqtt ? 'MQTT Broker' : 'HTTP Direct (ESP32)',
                  style: const TextStyle(color: AppColors.onBackground, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _useMqtt
                      ? 'Communicates via MQTT broker'
                      : 'Direct HTTP to ESP32 on same Wi-Fi',
                  style: const TextStyle(color: AppColors.onSurfaceMuted, fontSize: 13),
                ),
                secondary: Icon(
                  _useMqtt ? Icons.cloud_rounded : Icons.router_rounded,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── ESP32 HTTP Settings ──────────────────────────────────────
            if (!_useMqtt) ...[
              _SectionHeader(icon: Icons.developer_board_rounded, title: 'ESP32 Direct HTTP'),
              const SizedBox(height: 12),
              TextField(
                controller: _esp32IpCtrl,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: AppColors.onBackground),
                decoration: const InputDecoration(
                  labelText: 'ESP32 IP Address',
                  hintText: '192.168.4.1',
                  prefixIcon: Icon(Icons.lan_rounded, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Default: 192.168.4.1 (ESP32 AP mode)  •  Port 80',
                style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 12),
              ),
              const SizedBox(height: 24),
            ],

            // ── MQTT Settings ────────────────────────────────────────────
            if (_useMqtt) ...[
              _SectionHeader(icon: Icons.cloud_queue_rounded, title: 'MQTT Broker'),
              const SizedBox(height: 12),
              TextField(
                controller: _mqttBrokerCtrl,
                style: const TextStyle(color: AppColors.onBackground),
                decoration: const InputDecoration(
                  labelText: 'Broker IP / Hostname',
                  hintText: '192.168.1.100',
                  prefixIcon: Icon(Icons.cloud_rounded, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _mqttUserCtrl,
                style: const TextStyle(color: AppColors.onBackground),
                decoration: const InputDecoration(
                  labelText: 'Username (optional)',
                  prefixIcon: Icon(Icons.person_rounded, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _mqttPassCtrl,
                obscureText: _obscurePass,
                style: const TextStyle(color: AppColors.onBackground),
                decoration: InputDecoration(
                  labelText: 'Password (optional)',
                  prefixIcon: const Icon(Icons.lock_rounded, color: AppColors.primary),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePass ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                        color: AppColors.onSurfaceMuted),
                    onPressed: () => setState(() => _obscurePass = !_obscurePass),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // ── Save Button ──────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveSettings,
                icon: _isSaving
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.save_rounded),
                label: const Text('Save Connection Settings'),
              ),
            ),
            if (_saveMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (_saveError ? AppColors.error : AppColors.accent).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_saveMessage!,
                    style: TextStyle(color: _saveError ? AppColors.error : AppColors.accent)),
              ),
            ],
            const SizedBox(height: 32),

            // ── Admin PIN Change ─────────────────────────────────────────
            _SectionHeader(icon: Icons.pin_rounded, title: 'Change Admin PIN'),
            const SizedBox(height: 12),
            TextField(
              controller: _oldPinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: AppColors.onBackground),
              decoration: const InputDecoration(
                labelText: 'Current PIN',
                prefixIcon: Icon(Icons.lock_rounded, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: AppColors.onBackground),
              decoration: const InputDecoration(
                labelText: 'New PIN (min 4 digits)',
                prefixIcon: Icon(Icons.lock_open_rounded, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _changePin,
                icon: const Icon(Icons.sync_lock_rounded, color: AppColors.primary),
                label: const Text('Change PIN', style: TextStyle(color: AppColors.primary)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 8),
        Text(title.toUpperCase(),
            style: const TextStyle(
              color: AppColors.onSurfaceMuted, fontSize: 11,
              fontWeight: FontWeight.w700, letterSpacing: 1.2,
            )),
      ],
    );
  }
}
