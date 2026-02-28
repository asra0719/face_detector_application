// lib/features/door_control/data/services/esp32_service.dart
import '../../../../core/network/http_service.dart';
import '../../../../core/network/mqtt_service.dart';
import '../../../../core/security/secure_storage_service.dart';

enum DoorStatus { unknown, locked, unlocked }

class DoorControlService {
  final SecureStorageService _secureStorage;
  final MqttService _mqttService;
  HttpService? _httpService;

  DoorStatus _lastStatus = DoorStatus.unknown;
  DoorStatus get lastStatus => _lastStatus;

  DoorControlService({
    required SecureStorageService secureStorage,
    required MqttService mqttService,
  })  : _secureStorage = secureStorage,
        _mqttService = mqttService;

  Future<void> sendUnlock(String userName) async {
    final useMqtt = await _secureStorage.getUseMqtt();
    if (useMqtt) {
      await _sendViaMqtt(userName);
    } else {
      await _sendViaHttp(userName);
    }
    _lastStatus = DoorStatus.unlocked;
  }

  Future<void> _sendViaHttp(String userName) async {
    _httpService ??= HttpService(
      esp32Ip: await _secureStorage.getEsp32Ip(),
    );
    // Re-create service if IP may have changed
    final currentIp = await _secureStorage.getEsp32Ip();
    if (_httpService!.esp32Ip != currentIp) {
      _httpService = HttpService(esp32Ip: currentIp);
    }
    await _httpService!.sendUnlock(userName: userName);
  }

  Future<void> _sendViaMqtt(String userName) async {
    if (!_mqttService.isConnected) {
      await _connectMqtt();
    }
    await _mqttService.publishUnlock(userName);
  }

  Future<void> _connectMqtt() async {
    final broker = await _secureStorage.getMqttBroker();
    final user = await _secureStorage.getMqttUser();
    final pass = await _secureStorage.getMqttPass();
    await _mqttService.connect(
      broker: broker,
      username: user,
      password: pass,
    );
  }

  Future<DoorStatus> getStatus() async {
    final useMqtt = await _secureStorage.getUseMqtt();
    if (useMqtt) return _lastStatus;

    try {
      _httpService ??= HttpService(
        esp32Ip: await _secureStorage.getEsp32Ip(),
      );
      final status = await _httpService!.getDoorStatus();
      final isLocked = status['locked'] == true;
      _lastStatus = isLocked ? DoorStatus.locked : DoorStatus.unlocked;
    } catch (_) {
      _lastStatus = DoorStatus.unknown;
    }
    return _lastStatus;
  }

  void dispose() {
    _mqttService.dispose();
  }
}
