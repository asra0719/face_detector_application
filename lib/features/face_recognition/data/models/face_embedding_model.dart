// lib/features/face_recognition/data/models/face_embedding_model.dart
import 'package:hive/hive.dart';

part 'face_embedding_model.g.dart';

@HiveType(typeId: 0)
class FaceEmbeddingModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final List<double> embedding;

  @HiveField(3)
  final DateTime enrolledAt;

  @HiveField(4)
  final String? imagePath; // Optional thumbnail

  FaceEmbeddingModel({
    required this.id,
    required this.name,
    required this.embedding,
    required this.enrolledAt,
    this.imagePath,
  });

  @override
  String toString() => 'FaceEmbeddingModel(id: $id, name: $name)';
}
