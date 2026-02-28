// lib/features/face_recognition/presentation/providers/face_recognition_provider.dart
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../data/services/face_detection_service.dart';
import '../../data/services/face_embedding_service.dart';
import '../../data/services/liveness_service.dart';
import '../../data/repositories/face_repository_impl.dart';
import '../../../door_control/data/services/esp32_service.dart';
import '../../../logs/data/repositories/access_log_repository.dart';
import '../../../../shared/providers/app_providers.dart';

// ── State ─────────────────────────────────────────────────────────────────

enum ScanPhase { idle, detecting, livenessCheck, recognizing, success, denied, error }

class FaceRecognitionState {
  final ScanPhase phase;
  final String? recognizedName;
  final double? confidence;
  final String? errorMessage;
  final String livenessInstruction;
  final bool isLive;

  const FaceRecognitionState({
    this.phase = ScanPhase.idle,
    this.recognizedName,
    this.confidence,
    this.errorMessage,
    this.livenessInstruction = 'Position your face in the frame',
    this.isLive = false,
  });

  FaceRecognitionState copyWith({
    ScanPhase? phase,
    String? recognizedName,
    double? confidence,
    String? errorMessage,
    String? livenessInstruction,
    bool? isLive,
  }) {
    return FaceRecognitionState(
      phase: phase ?? this.phase,
      recognizedName: recognizedName ?? this.recognizedName,
      confidence: confidence ?? this.confidence,
      errorMessage: errorMessage ?? this.errorMessage,
      livenessInstruction: livenessInstruction ?? this.livenessInstruction,
      isLive: isLive ?? this.isLive,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────

class FaceRecognitionNotifier extends StateNotifier<FaceRecognitionState> {
  final FaceDetectionService _detector;
  final FaceEmbeddingService _embedder;
  final LivenessService _liveness;
  final FaceRepository _faceRepo;
  final DoorControlService _doorControl;
  final AccessLogRepository _logRepo;

  bool _isProcessing = false;
  bool _livenessComplete = false;
  Timer? _resetTimer;

  FaceRecognitionNotifier({
    required FaceDetectionService detector,
    required FaceEmbeddingService embedder,
    required LivenessService liveness,
    required FaceRepository faceRepo,
    required DoorControlService doorControl,
    required AccessLogRepository logRepo,
  })  : _detector = detector,
        _embedder = embedder,
        _liveness = liveness,
        _faceRepo = faceRepo,
        _doorControl = doorControl,
        _logRepo = logRepo,
        super(const FaceRecognitionState());

  void startScan() {
    _livenessComplete = false;
    _liveness.reset();
    _liveness.start();
    _resetTimer?.cancel();
    state = state.copyWith(
      phase: ScanPhase.detecting,
      livenessInstruction: _liveness.instructionText,
    );
  }

  void reset() {
    _resetTimer?.cancel();
    _isProcessing = false;
    _livenessComplete = false;
    _liveness.reset();
    state = const FaceRecognitionState();
  }

  Future<void> processFrame(
    CameraImage cameraImage,
    InputImageRotation rotation,
  ) async {
    if (_isProcessing || state.phase == ScanPhase.success || state.phase == ScanPhase.error) {
      return;
    }
    if (state.phase == ScanPhase.idle) return;

    _isProcessing = true;
    try {
      final result = await _detector.detectFromCameraImage(cameraImage, rotation);
      if (result == null) {
        _isProcessing = false;
        return;
      }

      // ── Liveness check phase ───────────────────────────────────────────
      if (!_livenessComplete) {
        state = state.copyWith(phase: ScanPhase.livenessCheck);
        final blinkDone = _liveness.processFrame(
          leftEyeOpen: result.leftEyeOpenProbability,
          rightEyeOpen: result.rightEyeOpenProbability,
        );

        if (_liveness.isTimedOut) {
          state = state.copyWith(
            phase: ScanPhase.error,
            errorMessage: 'Liveness check timed out. Tap to retry.',
          );
          _scheduleReset();
          _isProcessing = false;
          return;
        }

        state = state.copyWith(livenessInstruction: _liveness.instructionText);

        if (!blinkDone) {
          _isProcessing = false;
          return;
        }
        _livenessComplete = true;
      }

      // ── Recognition phase ──────────────────────────────────────────────
      state = state.copyWith(phase: ScanPhase.recognizing, isLive: true);

      if (!_faceRepo.hasEnrolledFaces) {
        state = state.copyWith(
          phase: ScanPhase.error,
          errorMessage: 'No faces enrolled. Ask admin to enroll faces first.',
        );
        _scheduleReset();
        _isProcessing = false;
        return;
      }

      await _embedder.initialize();
      final embedding = await _embedder.generateEmbedding(result.croppedFaceBytes);
      final recognition = _faceRepo.recognizeFace(embedding);

      if (recognition.isRecognized) {
        state = state.copyWith(
          phase: ScanPhase.success,
          recognizedName: recognition.userName,
          confidence: recognition.confidence,
        );
        // Send unlock command
        _doorControl.sendUnlock(recognition.userName!).catchError((e) {
          debugPrint('Unlock error: $e');
        });
        // Log the access
        _logRepo.addLog(
          userName: recognition.userName!,
          result: 'granted',
          confidence: recognition.confidence,
        );
        _scheduleReset(seconds: 4);
      } else {
        state = state.copyWith(phase: ScanPhase.denied);
        _logRepo.addLog(userName: 'Unknown', result: 'denied');
        _scheduleReset(seconds: 3);
      }
    } catch (e) {
      debugPrint('Face recognition error: $e');
      state = state.copyWith(
        phase: ScanPhase.error,
        errorMessage: 'Recognition error. Please try again.',
      );
      _scheduleReset();
    } finally {
      _isProcessing = false;
    }
  }

  void _scheduleReset({int seconds = 3}) {
    _resetTimer = Timer(Duration(seconds: seconds), reset);
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }
}

// ── Provider ──────────────────────────────────────────────────────────────

final faceRecognitionProvider =
    StateNotifierProvider<FaceRecognitionNotifier, FaceRecognitionState>((ref) {
  return FaceRecognitionNotifier(
    detector: ref.watch(faceDetectionServiceProvider),
    embedder: ref.watch(faceEmbeddingServiceProvider),
    liveness: ref.watch(livenessServiceProvider),
    faceRepo: ref.watch(faceRepositoryProvider),
    doorControl: ref.watch(doorControlServiceProvider),
    logRepo: ref.watch(accessLogRepositoryProvider),
  );
});
