// lib/core/config/app_config.dart
class AppConfig {
  AppConfig._();

  // ESP32 Direct HTTP
  static const String defaultEsp32Ip = '192.168.4.1';
  static const int esp32Port = 80;
  static const String unlockEndpoint = '/unlock';
  static const String statusEndpoint = '/status';
  static const String esp32AuthToken = 'FACE_LOCK_SECRET_2024';

  // MQTT
  static const String defaultMqttBroker = '192.168.1.100';
  static const int mqttPort = 1883;
  static const int mqttTlsPort = 8883;
  static const String mqttClientId = 'face_lock_flutter_app';
  static const String mqttUnlockTopic = 'door/unlock';
  static const String mqttStatusTopic = 'door/status';
  static const String mqttLogTopic = 'door/logs';

  // Face Recognition Thresholds
  static const double faceMatchThreshold = 0.40; // cosine distance
  static const int minFaceSize = 100; // pixels
  static const int embeddingSize = 128;

  // Liveness
  static const double blinkThreshold = 0.3; // eye open prob
  static const int livenessTimeoutSeconds = 8;

  // Security
  static const String secureKeyEsp32Ip = 'esp32_ip';
  static const String secureKeyMqttBroker = 'mqtt_broker';
  static const String secureKeyMqttUser = 'mqtt_user';
  static const String secureKeyMqttPass = 'mqtt_pass';
  static const String secureKeyAdminPin = 'admin_pin';
  static const String secureKeyUseMqtt = 'use_mqtt';
  static const String defaultAdminPin = '1234';

  // Unlock
  static const int unlockDurationSeconds = 5;
  static const int httpTimeoutSeconds = 5;
  static const int httpMaxRetries = 3;
}
