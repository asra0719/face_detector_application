// lib/core/network/http_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../error/failures.dart';

class HttpService {
  final String esp32Ip;

  HttpService({required this.esp32Ip});

  String get _baseUrl => 'http://$esp32Ip:${AppConfig.esp32Port}';

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AppConfig.esp32AuthToken}',
      };

  /// Send unlock command to ESP32 with retry logic
  Future<void> sendUnlock({String? userName}) async {
    AppFailure? lastFailure;
    for (int attempt = 1; attempt <= AppConfig.httpMaxRetries; attempt++) {
      try {
        final response = await http
            .post(
              Uri.parse('$_baseUrl${AppConfig.unlockEndpoint}'),
              headers: _headers,
              body: jsonEncode({
                'cmd': 'unlock',
                'user': userName ?? 'Unknown',
                'duration': AppConfig.unlockDurationSeconds,
                'timestamp': DateTime.now().toIso8601String(),
              }),
            )
            .timeout(Duration(seconds: AppConfig.httpTimeoutSeconds));

        if (response.statusCode == 200 || response.statusCode == 204) {
          return; // Success
        } else {
          lastFailure = NetworkFailure('ESP32 returned ${response.statusCode}');
        }
      } on SocketException catch (e) {
        lastFailure = NetworkFailure('Cannot reach ESP32: $e');
      } on TimeoutException {
        lastFailure = const TimeoutFailure();
      } catch (e) {
        lastFailure = NetworkFailure('Unexpected error: $e');
      }

      if (attempt < AppConfig.httpMaxRetries) {
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
    throw lastFailure!;
  }

  /// Get current door status
  Future<Map<String, dynamic>> getDoorStatus() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl${AppConfig.statusEndpoint}'),
            headers: _headers,
          )
          .timeout(Duration(seconds: AppConfig.httpTimeoutSeconds));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      throw NetworkFailure('Status check failed: ${response.statusCode}');
    } on SocketException catch (e) {
      throw NetworkFailure('Cannot reach ESP32: $e');
    } catch (_) {
      throw const TimeoutFailure();
    }
  }
}
