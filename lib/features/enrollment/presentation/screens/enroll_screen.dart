// lib/features/enrollment/presentation/screens/enroll_screen.dart
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/app_providers.dart';

enum EnrollStep { capture, name, saving, done }

class EnrollScreen extends ConsumerStatefulWidget {
  const EnrollScreen({super.key});

  @override
  ConsumerState<EnrollScreen> createState() => _EnrollScreenState();
}

class _EnrollScreenState extends ConsumerState<EnrollScreen> {
  CameraController? _camera;
  bool _cameraReady = false;
  EnrollStep _step = EnrollStep.capture;
  File? _capturedImage;
  String? _error;
  final TextEditingController _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;
    final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first);
    _camera = CameraController(front, ResolutionPreset.high, enableAudio: false);
    await _camera!.initialize();
    if (mounted) setState(() => _cameraReady = true);
  }

  Future<void> _captureAndDetect() async {
    if (_camera == null || !_cameraReady) return;
    try {
      final xFile = await _camera!.takePicture();
      final file = File(xFile.path);
      final detector = ref.read(faceDetectionServiceProvider);
      final result = await detector.detectFromFile(file);
      if (result == null) {
        setState(() => _error = 'No face detected. Please try again in good lighting.');
        return;
      }
      setState(() {
        _capturedImage = file;
        _step = EnrollStep.name;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Capture failed: $e');
    }
  }

  Future<void> _saveEnrollment() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a name');
      return;
    }
    setState(() { _step = EnrollStep.saving; _error = null; });
    try {
      final detector = ref.read(faceDetectionServiceProvider);
      final embedder = ref.read(faceEmbeddingServiceProvider);
      final repo = ref.read(faceRepositoryProvider);

      final detResult = await detector.detectFromFile(_capturedImage!);
      if (detResult == null) throw Exception('Face detection failed on captured image');

      await embedder.initialize();
      final embedding = await embedder.generateEmbedding(detResult.croppedFaceBytes);
      await repo.enrollFace(name: name, embedding: embedding, imagePath: _capturedImage!.path);

      setState(() => _step = EnrollStep.done);
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) context.goNamed('home');
    } catch (e) {
      setState(() { _step = EnrollStep.name; _error = 'Enrollment failed: $e'; });
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Enroll New Face'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.goNamed('home'),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_step) {
      case EnrollStep.capture:
        return _CaptureStep(
          cameraReady: _cameraReady,
          camera: _camera,
          error: _error,
          onCapture: _captureAndDetect,
        );
      case EnrollStep.name:
        return _NameStep(
          image: _capturedImage!,
          nameCtrl: _nameCtrl,
          error: _error,
          onSave: _saveEnrollment,
          onRetake: () => setState(() { _step = EnrollStep.capture; _capturedImage = null; }),
        );
      case EnrollStep.saving:
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 20),
              Text('Saving face data...', style: TextStyle(color: AppColors.onSurface)),
            ],
          ),
        );
      case EnrollStep.done:
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 72),
              SizedBox(height: 20),
              Text('Face enrolled successfully!',
                  style: TextStyle(color: AppColors.accent, fontSize: 18, fontWeight: FontWeight.w600)),
            ],
          ),
        );
    }
  }
}

class _CaptureStep extends StatelessWidget {
  final bool cameraReady;
  final CameraController? camera;
  final String? error;
  final VoidCallback onCapture;
  const _CaptureStep({required this.cameraReady, required this.camera,
      required this.error, required this.onCapture});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cameraReady && camera != null)
                ClipRRect(child: CameraPreview(camera!))
              else
                const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              // Oval guide
              Center(
                child: Container(
                  width: 220, height: 280,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary, width: 2),
                    borderRadius: BorderRadius.circular(160),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              if (error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.error.withOpacity(0.4)),
                  ),
                  child: Text(error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
              const Text('Center your face in the oval',
                  style: TextStyle(color: AppColors.onSurfaceMuted, fontSize: 14)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onCapture,
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text('Capture'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NameStep extends StatelessWidget {
  final File image;
  final TextEditingController nameCtrl;
  final String? error;
  final VoidCallback onSave;
  final VoidCallback onRetake;
  const _NameStep({required this.image, required this.nameCtrl,
      required this.error, required this.onSave, required this.onRetake});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(120),
            child: Image.file(image, width: 160, height: 160, fit: BoxFit.cover),
          ),
          const SizedBox(height: 8),
          const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 28),
          const SizedBox(height: 6),
          const Text('Face detected!', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600)),
          const SizedBox(height: 32),
          TextField(
            controller: nameCtrl,
            autofocus: true,
            style: const TextStyle(color: AppColors.onBackground),
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              hintText: 'e.g. Alice Johnson',
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: onSave, child: const Text('Save & Enroll')),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: onRetake,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retake Photo'),
            ),
          ),
        ],
      ),
    );
  }
}
