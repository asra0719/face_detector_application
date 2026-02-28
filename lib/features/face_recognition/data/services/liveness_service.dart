// lib/features/face_recognition/data/services/liveness_service.dart
import 'package:flutter/foundation.dart';
import '../../../../core/config/app_config.dart';

enum LivenessState { idle, waitingForBlink, blinkDetected, timeout }

class LivenessService {
  LivenessState _state = LivenessState.idle;
  DateTime? _startTime;
  int _blinkCount = 0;
  static const int requiredBlinks = 1;

  LivenessState get state => _state;
  bool get isComplete => _state == LivenessState.blinkDetected;

  void start() {
    _state = LivenessState.waitingForBlink;
    _startTime = DateTime.now();
    _blinkCount = 0;
    debugPrint('Liveness check started');
  }

  void reset() {
    _state = LivenessState.idle;
    _startTime = null;
    _blinkCount = 0;
  }

  /// Called on each camera frame with eye open probabilities
  /// Returns true if liveness check is complete
  bool processFrame({
    required double leftEyeOpen,
    required double rightEyeOpen,
  }) {
    if (_state != LivenessState.waitingForBlink) return isComplete;

    // Check timeout
    if (_startTime != null) {
      final elapsed = DateTime.now().difference(_startTime!).inSeconds;
      if (elapsed >= AppConfig.livenessTimeoutSeconds) {
        _state = LivenessState.timeout;
        debugPrint('Liveness check timed out');
        return false;
      }
    }

    // Detect blink: both eyes closed
    final bothEyesClosed = leftEyeOpen < AppConfig.blinkThreshold &&
        rightEyeOpen < AppConfig.blinkThreshold;

    if (bothEyesClosed) {
      _blinkCount++;
      debugPrint('Blink detected! Count: $_blinkCount');
      if (_blinkCount >= requiredBlinks) {
        _state = LivenessState.blinkDetected;
        return true;
      }
    }

    return false;
  }

  bool get isTimedOut => _state == LivenessState.timeout;
  bool get isWaiting => _state == LivenessState.waitingForBlink;

  String get instructionText {
    switch (_state) {
      case LivenessState.idle:
        return 'Position your face in the frame';
      case LivenessState.waitingForBlink:
        return 'Please blink naturally to verify liveness';
      case LivenessState.blinkDetected:
        return 'Liveness confirmed ✓';
      case LivenessState.timeout:
        return 'Liveness check timed out. Please try again.';
    }
  }
}
