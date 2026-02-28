// lib/core/network/mqtt_service.dart
import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../config/app_config.dart';
import '../error/failures.dart';

enum MqttConnectionState { disconnected, connecting, connected, error }

class MqttService {
  MqttServerClient? _client;

  final _connectionStateController = StreamController<MqttConnectionState>.broadcast();
  Stream<MqttConnectionState> get connectionState => _connectionStateController.stream;
  MqttConnectionState _currentState = MqttConnectionState.disconnected;

  Future<void> connect({
    required String broker,
    int port = AppConfig.mqttPort,
    String? username,
    String? password,
  }) async {
    _client = MqttServerClient.withPort(broker, AppConfig.mqttClientId, port);
    _client!.logging(on: false);
    _client!.keepAlivePeriod = 30;
    _client!.autoReconnect = true;
    _client!.connectTimeoutPeriod = 5000;

    _client!.onDisconnected = _onDisconnected;
    _client!.onConnected = _onConnected;
    _client!.onAutoReconnect = _onAutoReconnect;

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(AppConfig.mqttClientId)
        .withWillTopic('door/lwt')
        .withWillMessage('offline')
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);

    if (username != null && username.isNotEmpty) {
      connMessage.authenticateAs(username, password ?? '');
    }

    _client!.connectionMessage = connMessage;

    _updateState(MqttConnectionState.connecting);
    try {
      await _client!.connect();
    } catch (e) {
      _client!.disconnect();
      _updateState(MqttConnectionState.error);
      throw NetworkFailure('MQTT connect failed: $e');
    }

    if (_client!.connectionStatus!.state != MqttConnectionState.connected) {
      _updateState(MqttConnectionState.error);
      throw const NetworkFailure('MQTT broker rejected connection.');
    }
  }

  Future<void> publishUnlock(String userName) async {
    if (_client == null || _currentState != MqttConnectionState.connected) {
      throw const NetworkFailure('MQTT not connected.');
    }

    final payload = '{"cmd":"unlock","user":"$userName","duration":${AppConfig.unlockDurationSeconds},'
        '"timestamp":"${DateTime.now().toIso8601String()}"}';

    final builder = MqttClientPayloadBuilder();
    builder.addString(payload);

    _client!.publishMessage(
      AppConfig.mqttUnlockTopic,
      MqttQos.atLeastOnce,
      builder.payload!,
      retain: false,
    );
  }

  void subscribeToStatus(Function(String) onMessage) {
    if (_client == null) return;
    _client!.subscribe(AppConfig.mqttStatusTopic, MqttQos.atLeastOnce);
    _client!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> events) {
      for (final event in events) {
        if (event.topic == AppConfig.mqttStatusTopic) {
          final recMess = event.payload as MqttPublishMessage;
          final message = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
          onMessage(message);
        }
      }
    });
  }

  void disconnect() {
    _client?.disconnect();
    _updateState(MqttConnectionState.disconnected);
  }

  bool get isConnected => _currentState == MqttConnectionState.connected;

  void _onConnected() => _updateState(MqttConnectionState.connected);
  void _onDisconnected() => _updateState(MqttConnectionState.disconnected);
  void _onAutoReconnect() => _updateState(MqttConnectionState.connecting);

  void _updateState(MqttConnectionState state) {
    _currentState = state;
    _connectionStateController.add(state);
  }

  void dispose() {
    disconnect();
    _connectionStateController.close();
  }
}
