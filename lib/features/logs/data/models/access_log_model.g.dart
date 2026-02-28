// GENERATED CODE - DO NOT MODIFY BY HAND
// lib/features/logs/data/models/access_log_model.g.dart

part of 'access_log_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AccessLogModelAdapter extends TypeAdapter<AccessLogModel> {
  @override
  final int typeId = 1;

  @override
  AccessLogModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AccessLogModel(
      id: fields[0] as String,
      userName: fields[1] as String,
      timestamp: fields[2] as DateTime,
      result: fields[3] as String,
      errorMessage: fields[4] as String?,
      confidence: fields[5] as double?,
    );
  }

  @override
  void write(BinaryWriter writer, AccessLogModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userName)
      ..writeByte(2)
      ..write(obj.timestamp)
      ..writeByte(3)
      ..write(obj.result)
      ..writeByte(4)
      ..write(obj.errorMessage)
      ..writeByte(5)
      ..write(obj.confidence);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccessLogModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
