// lib/features/logs/data/models/access_log_model.dart
import 'package:hive/hive.dart';

part 'access_log_model.g.dart';

enum AccessResult { granted, denied, error }

@HiveType(typeId: 1)
class AccessLogModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String userName; // 'Unknown' if not recognized

  @HiveField(2)
  final DateTime timestamp;

  @HiveField(3)
  final String result; // 'granted' | 'denied' | 'error'

  @HiveField(4)
  final String? errorMessage;

  @HiveField(5)
  final double? confidence; // match confidence 0.0-1.0

  AccessLogModel({
    required this.id,
    required this.userName,
    required this.timestamp,
    required this.result,
    this.errorMessage,
    this.confidence,
  });

  AccessResult get accessResult {
    switch (result) {
      case 'granted':
        return AccessResult.granted;
      case 'denied':
        return AccessResult.denied;
      default:
        return AccessResult.error;
    }
  }
}
