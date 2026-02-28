// lib/features/logs/data/repositories/access_log_repository.dart
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/access_log_model.dart';

class AccessLogRepository {
  static const String _boxName = 'access_logs';
  static const int _maxLogs = 500;
  static const _uuid = Uuid();

  Box<AccessLogModel>? _box;

  Future<void> initialize() async {
    _box = await Hive.openBox<AccessLogModel>(_boxName);
  }

  Box<AccessLogModel> get _getBox {
    if (_box == null || !_box!.isOpen) throw Exception('AccessLog DB not initialized');
    return _box!;
  }

  Future<AccessLogModel> addLog({
    required String userName,
    required String result, // 'granted' | 'denied' | 'error'
    String? errorMessage,
    double? confidence,
  }) async {
    final log = AccessLogModel(
      id: _uuid.v4(),
      userName: userName,
      timestamp: DateTime.now(),
      result: result,
      errorMessage: errorMessage,
      confidence: confidence,
    );
    final box = _getBox;
    await box.put(log.id, log);

    // Trim to max entries (oldest first)
    if (box.length > _maxLogs) {
      final keys = box.keys.toList()..sort();
      await box.delete(keys.first);
    }
    return log;
  }

  List<AccessLogModel> getAll({int limit = 100}) {
    final logs = _getBox.values.toList();
    logs.sort((a, b) => b.timestamp.compareTo(a.timestamp)); // newest first
    return logs.take(limit).toList();
  }

  Future<void> clearAll() async => await _getBox.clear();
}
