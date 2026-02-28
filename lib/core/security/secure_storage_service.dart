// lib/core/security/secure_storage_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // ── Admin PIN ──────────────────────────────────────────────────────────────
  Future<String> getAdminPin() async {
    return await _storage.read(key: AppConfig.secureKeyAdminPin) ?? AppConfig.defaultAdminPin;
  }

  Future<void> setAdminPin(String pin) async {
    await _storage.write(key: AppConfig.secureKeyAdminPin, value: pin);
  }

  Future<bool> validatePin(String pin) async {
    final stored = await getAdminPin();
    return stored == pin;
  }

  // ── ESP32 HTTP settings ───────────────────────────────────────────────────
  Future<String> getEsp32Ip() async {
    return await _storage.read(key: AppConfig.secureKeyEsp32Ip) ?? AppConfig.defaultEsp32Ip;
  }

  Future<void> setEsp32Ip(String ip) async {
    await _storage.write(key: AppConfig.secureKeyEsp32Ip, value: ip);
  }

  // ── MQTT settings ─────────────────────────────────────────────────────────
  Future<String> getMqttBroker() async {
    return await _storage.read(key: AppConfig.secureKeyMqttBroker) ?? AppConfig.defaultMqttBroker;
  }

  Future<void> setMqttBroker(String broker) async {
    await _storage.write(key: AppConfig.secureKeyMqttBroker, value: broker);
  }

  Future<String?> getMqttUser() async {
    return await _storage.read(key: AppConfig.secureKeyMqttUser);
  }

  Future<void> setMqttUser(String user) async {
    await _storage.write(key: AppConfig.secureKeyMqttUser, value: user);
  }

  Future<String?> getMqttPass() async {
    return await _storage.read(key: AppConfig.secureKeyMqttPass);
  }

  Future<void> setMqttPass(String pass) async {
    await _storage.write(key: AppConfig.secureKeyMqttPass, value: pass);
  }

  // ── Communication mode ────────────────────────────────────────────────────
  Future<bool> getUseMqtt() async {
    final val = await _storage.read(key: AppConfig.secureKeyUseMqtt);
    return val == 'true';
  }

  Future<void> setUseMqtt(bool useMqtt) async {
    await _storage.write(key: AppConfig.secureKeyUseMqtt, value: useMqtt.toString());
  }

  // ── Clear all ─────────────────────────────────────────────────────────────
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
