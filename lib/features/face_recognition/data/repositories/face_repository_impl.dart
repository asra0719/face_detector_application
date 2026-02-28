// lib/features/face_recognition/data/repositories/face_repository_impl.dart
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/error/failures.dart';
import '../models/face_embedding_model.dart';
import '../services/face_embedding_service.dart';

class RecognitionResult {
  final bool isRecognized;
  final String? userName;
  final String? userId;
  final double? confidence; // 0-1 (1 = perfect match)
  final AppFailure? failure;

  const RecognitionResult.success({
    required this.userName,
    required this.userId,
    required this.confidence,
  })  : isRecognized = true,
        failure = null;

  const RecognitionResult.denied()
      : isRecognized = false,
        userName = null,
        userId = null,
        confidence = null,
        failure = null;

  const RecognitionResult.failed(this.failure)
      : isRecognized = false,
        userName = null,
        userId = null,
        confidence = null;
}

class FaceRepository {
  static const String _boxName = 'face_embeddings';
  static const _uuid = Uuid();

  Box<FaceEmbeddingModel>? _box;

  Future<void> initialize() async {
    _box = await Hive.openBox<FaceEmbeddingModel>(_boxName);
  }

  Box<FaceEmbeddingModel> get _getBox {
    if (_box == null || !_box!.isOpen) {
      throw const StorageFailure('Face database not initialized.');
    }
    return _box!;
  }

  Future<String> enrollFace({
    required String name,
    required List<double> embedding,
    String? imagePath,
  }) async {
    final id = _uuid.v4();
    final model = FaceEmbeddingModel(
      id: id,
      name: name,
      embedding: embedding,
      enrolledAt: DateTime.now(),
      imagePath: imagePath,
    );
    await _getBox.put(id, model);
    return id;
  }

  /// Compare embedding against all enrolled faces using cosine distance
  RecognitionResult recognizeFace(List<double> embedding) {
    final box = _getBox;
    if (box.isEmpty) {
      return const RecognitionResult.failed(NoEnrolledFacesFailure());
    }

    double bestDistance = double.infinity;
    FaceEmbeddingModel? bestMatch;

    for (final stored in box.values) {
      final distance = FaceEmbeddingService.cosineDistance(embedding, stored.embedding);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestMatch = stored;
      }
    }

    if (bestMatch != null && bestDistance <= AppConfig.faceMatchThreshold) {
      final confidence = 1.0 - (bestDistance / AppConfig.faceMatchThreshold);
      return RecognitionResult.success(
        userName: bestMatch.name,
        userId: bestMatch.id,
        confidence: confidence.clamp(0.0, 1.0),
      );
    }

    return const RecognitionResult.denied();
  }

  List<FaceEmbeddingModel> getAllEnrolledFaces() {
    return _getBox.values.toList();
  }

  Future<void> deleteEnrolledFace(String id) async {
    await _getBox.delete(id);
  }

  Future<void> clearAll() async {
    await _getBox.clear();
  }

  int get enrolledCount => _box?.length ?? 0;

  bool get hasEnrolledFaces => enrolledCount > 0;
}
