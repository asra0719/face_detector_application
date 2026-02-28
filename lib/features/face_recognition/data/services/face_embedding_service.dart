// lib/features/face_recognition/data/services/face_embedding_service.dart
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'dart:math' as math;
import '../../../../core/config/app_config.dart';
import '../../../../core/error/failures.dart';

class FaceEmbeddingService {
  Interpreter? _interpreter;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/mobilefacenet.tflite');
      _initialized = true;
      debugPrint('MobileFaceNet model loaded successfully');
    } catch (e) {
      throw const ModelLoadFailure();
    }
  }

  /// Generate 128-dim embedding from normalized 112x112 face pixels
  Future<List<double>> generateEmbedding(List<double> normalizedFacePixels) async {
    if (!_initialized || _interpreter == null) {
      await initialize();
    }

    // Reshape: [1, 112, 112, 3]
    final input = _reshapeToInputTensor(normalizedFacePixels);
    final output = List.generate(1, (_) => List.filled(AppConfig.embeddingSize, 0.0));

    _interpreter!.run(input, output);

    final embedding = output[0];
    return _l2Normalize(embedding);
  }

  /// Cosine distance between two embeddings (0.0 = identical, 2.0 = opposite)
  static double cosineDistance(List<double> a, List<double> b) {
    if (a.length != b.length) return 2.0;
    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;
    for (int i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA == 0.0 || normB == 0.0) return 2.0;
    return 1.0 - (dotProduct / (math.sqrt(normA) * math.sqrt(normB)));
  }

  List<double> _l2Normalize(List<double> embedding) {
    double norm = math.sqrt(embedding.fold(0.0, (sum, e) => sum + e * e));
    if (norm == 0.0) return embedding;
    return embedding.map((e) => e / norm).toList();
  }

  /// Reshape flat pixel list [112*112*3] → [1][112][112][3] tensor
  List<List<List<List<double>>>> _reshapeToInputTensor(List<double> flat) {
    const int size = 112;
    const int channels = 3;
    final batch = List.generate(
      1,
      (_) => List.generate(
        size,
        (y) => List.generate(
          size,
          (x) => List.generate(
            channels,
            (c) => flat[(y * size + x) * channels + c],
          ),
        ),
      ),
    );
    return batch;
  }

  void dispose() {
    _interpreter?.close();
    _initialized = false;
  }
}
