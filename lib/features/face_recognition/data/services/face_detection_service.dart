// lib/features/face_recognition/data/services/face_detection_service.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import '../../../../core/config/app_config.dart';

class FaceDetectionResult {
  final List<double> croppedFaceBytes; // normalized 112x112 face
  final Face face;
  final double leftEyeOpenProbability;
  final double rightEyeOpenProbability;

  const FaceDetectionResult({
    required this.croppedFaceBytes,
    required this.face,
    required this.leftEyeOpenProbability,
    required this.rightEyeOpenProbability,
  });

  bool get isBlinking =>
      leftEyeOpenProbability < AppConfig.blinkThreshold ||
      rightEyeOpenProbability < AppConfig.blinkThreshold;
}

class FaceDetectionService {
  late final FaceDetector _detector;
  bool _initialized = false;

  void initialize() {
    if (_initialized) return;
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true, // eye open probability
        enableLandmarks: true,
        enableTracking: true,
        minFaceSize: 0.15,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
    _initialized = true;
  }

  Future<FaceDetectionResult?> detectFromCameraImage(
    CameraImage cameraImage,
    InputImageRotation rotation,
  ) async {
    final inputImage = _cameraImageToInputImage(cameraImage, rotation);
    return _detect(inputImage, cameraImage.width, cameraImage.height);
  }

  Future<FaceDetectionResult?> detectFromFile(File imageFile) async {
    final inputImage = InputImage.fromFilePath(imageFile.path);
    final decoded = img.decodeImage(await imageFile.readAsBytes());
    if (decoded == null) return null;
    return _detect(inputImage, decoded.width, decoded.height);
  }

  Future<FaceDetectionResult?> _detect(
    InputImage inputImage,
    int imageWidth,
    int imageHeight,
  ) async {
    final faces = await _detector.processImage(inputImage);
    if (faces.isEmpty) return null;

    // Pick the largest face
    final face = faces.reduce((a, b) =>
        (a.boundingBox.width * a.boundingBox.height) >
                (b.boundingBox.width * b.boundingBox.height)
            ? a
            : b);

    if (face.boundingBox.width < AppConfig.minFaceSize) return null;

    // Crop & normalize face to 112x112 for MobileFaceNet
    final croppedFace = await _cropAndNormalizeFace(inputImage, face, imageWidth, imageHeight);
    if (croppedFace == null) return null;

    return FaceDetectionResult(
      croppedFaceBytes: croppedFace,
      face: face,
      leftEyeOpenProbability: face.leftEyeOpenProbability ?? 1.0,
      rightEyeOpenProbability: face.rightEyeOpenProbability ?? 1.0,
    );
  }

  Future<List<double>?> _cropAndNormalizeFace(
    InputImage inputImage,
    Face face,
    int width,
    int height,
  ) async {
    try {
      // Get raw bytes from InputImage
      Uint8List? rawBytes;
      if (inputImage.bytes != null) {
        rawBytes = inputImage.bytes!;
      } else if (inputImage.filePath != null) {
        rawBytes = await File(inputImage.filePath!).readAsBytes();
      } else {
        return null;
      }

      img.Image? image = img.decodeImage(rawBytes);
      if (image == null) return null;

      // Expand bounding box slightly for better embedding
      final rect = face.boundingBox;
      final padding = rect.width * 0.15;
      final left = (rect.left - padding).clamp(0, image.width - 1).toInt();
      final top = (rect.top - padding).clamp(0, image.height - 1).toInt();
      final right = (rect.right + padding).clamp(0, image.width).toInt();
      final bottom = (rect.bottom + padding).clamp(0, image.height).toInt();

      final cropped = img.copyCrop(image,
          x: left, y: top, width: right - left, height: bottom - top);
      final resized = img.copyResize(cropped, width: 112, height: 112);

      // Normalize to [-1, 1] for MobileFaceNet
      final normalized = <double>[];
      for (int y = 0; y < 112; y++) {
        for (int x = 0; x < 112; x++) {
          final pixel = resized.getPixel(x, y);
          normalized.add((pixel.r - 127.5) / 128.0);
          normalized.add((pixel.g - 127.5) / 128.0);
          normalized.add((pixel.b - 127.5) / 128.0);
        }
      }
      return normalized;
    } catch (e) {
      debugPrint('Face crop error: $e');
      return null;
    }
  }

  InputImage _cameraImageToInputImage(
    CameraImage image,
    InputImageRotation rotation,
  ) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: ui.Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: Platform.isAndroid
            ? InputImageFormat.nv21
            : InputImageFormat.bgra8888,
        bytesPerRow: image.planes[0].bytesPerRow,
      ),
    );
  }

  void dispose() {
    if (_initialized) {
      _detector.close();
      _initialized = false;
    }
  }
}
