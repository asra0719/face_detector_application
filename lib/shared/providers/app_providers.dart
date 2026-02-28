// lib/shared/providers/app_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/security/secure_storage_service.dart';
import '../../core/network/mqtt_service.dart';
import '../../features/face_recognition/data/services/face_detection_service.dart';
import '../../features/face_recognition/data/services/face_embedding_service.dart';
import '../../features/face_recognition/data/services/liveness_service.dart';
import '../../features/face_recognition/data/repositories/face_repository_impl.dart';
import '../../features/door_control/data/services/esp32_service.dart';
import '../../features/logs/data/repositories/access_log_repository.dart';

// ── Core Services ──────────────────────────────────────────────────────────

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final mqttServiceProvider = Provider<MqttService>((ref) {
  final service = MqttService();
  ref.onDispose(service.dispose);
  return service;
});

// ── Face Recognition ──────────────────────────────────────────────────────

final faceDetectionServiceProvider = Provider<FaceDetectionService>((ref) {
  final service = FaceDetectionService();
  service.initialize();
  ref.onDispose(service.dispose);
  return service;
});

final faceEmbeddingServiceProvider = Provider<FaceEmbeddingService>((ref) {
  final service = FaceEmbeddingService();
  ref.onDispose(service.dispose);
  return service;
});

final livenessServiceProvider = Provider<LivenessService>((ref) {
  return LivenessService();
});

final faceRepositoryProvider = Provider<FaceRepository>((ref) {
  return FaceRepository();
});

// ── Door Control ──────────────────────────────────────────────────────────

final doorControlServiceProvider = Provider<DoorControlService>((ref) {
  final service = DoorControlService(
    secureStorage: ref.watch(secureStorageProvider),
    mqttService: ref.watch(mqttServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

// ── Access Logs ───────────────────────────────────────────────────────────

final accessLogRepositoryProvider = Provider<AccessLogRepository>((ref) {
  return AccessLogRepository();
});
