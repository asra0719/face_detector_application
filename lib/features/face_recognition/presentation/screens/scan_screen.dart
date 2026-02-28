// lib/features/face_recognition/presentation/screens/scan_screen.dart
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/face_recognition_provider.dart';
import '../widgets/face_scan_overlay.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isStreaming = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras.isEmpty) return;

    // Prefer front camera for face scanning
    final front = _cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => _cameras.first,
    );

    _cameraController = CameraController(
      front,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );

    try {
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() => _isCameraInitialized = true);

      // Start scan after init
      ref.read(faceRecognitionProvider.notifier).startScan();
      _startImageStream(front.sensorOrientation);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  void _startImageStream(int sensorOrientation) {
    if (_isStreaming) return;
    _isStreaming = true;

    final rotation = _rotationFromSensor(sensorOrientation);
    _cameraController!.startImageStream((CameraImage image) {
      ref.read(faceRecognitionProvider.notifier).processFrame(image, rotation);
    });
  }

  InputImageRotation _rotationFromSensor(int sensorOrientation) {
    switch (sensorOrientation) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _cameraController!.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    ref.read(faceRecognitionProvider.notifier).reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(faceRecognitionProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── Camera Preview ───────────────────────────────────────────
            if (_isCameraInitialized && _cameraController != null)
              CameraPreview(_cameraController!)
            else
              const Center(child: CircularProgressIndicator(color: AppColors.primary)),

            // ── Scan Overlay ─────────────────────────────────────────────
            FaceScanOverlay(scanState: scanState),

            // ── Top Bar ──────────────────────────────────────────────────
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => context.goNamed('home'),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Face Recognition',
                        style: TextStyle(color: Colors.white, fontFamily: 'Inter',
                            fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
            ),

            // ── Bottom Status Panel ───────────────────────────────────────
            _BottomStatusPanel(scanState: scanState),
          ],
        ),
      ),
    );
  }
}

class _BottomStatusPanel extends StatelessWidget {
  final FaceRecognitionState scanState;
  const _BottomStatusPanel({required this.scanState});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.7),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _borderColor.withOpacity(0.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _buildStatusIcon(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _statusTitle,
                        style: TextStyle(
                          color: _borderColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _subtitle,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13, fontFamily: 'Inter'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (scanState.phase == ScanPhase.success) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: scanState.confidence,
                backgroundColor: Colors.white12,
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text(
                '${((scanState.confidence ?? 0) * 100).toStringAsFixed(0)}% match confidence • Door unlocking...',
                style: const TextStyle(color: Colors.white54, fontSize: 11, fontFamily: 'Inter'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color get _borderColor {
    switch (scanState.phase) {
      case ScanPhase.success: return AppColors.accent;
      case ScanPhase.denied: return AppColors.error;
      case ScanPhase.error: return AppColors.warning;
      default: return AppColors.primary;
    }
  }

  Widget _buildStatusIcon() {
    switch (scanState.phase) {
      case ScanPhase.success:
        return Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.2), shape: BoxShape.circle),
          child: const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 26),
        );
      case ScanPhase.denied:
        return Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: AppColors.error.withOpacity(0.2), shape: BoxShape.circle),
          child: const Icon(Icons.cancel_rounded, color: AppColors.error, size: 26),
        );
      case ScanPhase.livenessCheck:
        return Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.2), shape: BoxShape.circle),
          child: const Icon(Icons.remove_red_eye_rounded, color: AppColors.primary, size: 26),
        );
      default:
        return Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.15), shape: BoxShape.circle),
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
          ),
        );
    }
  }

  String get _statusTitle {
    switch (scanState.phase) {
      case ScanPhase.idle: return 'Ready to Scan';
      case ScanPhase.detecting: return 'Detecting Face...';
      case ScanPhase.livenessCheck: return 'Liveness Check';
      case ScanPhase.recognizing: return 'Recognizing...';
      case ScanPhase.success: return 'Welcome, ${scanState.recognizedName}!';
      case ScanPhase.denied: return 'Access Denied';
      case ScanPhase.error: return 'Error';
    }
  }

  String get _subtitle {
    switch (scanState.phase) {
      case ScanPhase.idle: return 'Position your face in the frame';
      case ScanPhase.detecting: return 'Looking for a face...';
      case ScanPhase.livenessCheck: return scanState.livenessInstruction;
      case ScanPhase.recognizing: return 'Comparing with enrolled faces...';
      case ScanPhase.success: return 'Door unlocking now';
      case ScanPhase.denied: return 'Face not recognized. Access denied.';
      case ScanPhase.error: return scanState.errorMessage ?? 'Please try again';
    }
  }
}
