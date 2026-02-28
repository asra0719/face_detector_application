// GENERATED CODE - DO NOT MODIFY BY HAND
// lib/features/face_recognition/data/models/face_embedding_model.g.dart

part of 'face_embedding_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FaceEmbeddingModelAdapter extends TypeAdapter<FaceEmbeddingModel> {
  @override
  final int typeId = 0;

  @override
  FaceEmbeddingModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FaceEmbeddingModel(
      id: fields[0] as String,
      name: fields[1] as String,
      embedding: (fields[2] as List).cast<double>(),
      enrolledAt: fields[3] as DateTime,
      imagePath: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, FaceEmbeddingModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.embedding)
      ..writeByte(3)
      ..write(obj.enrolledAt)
      ..writeByte(4)
      ..write(obj.imagePath);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FaceEmbeddingModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
