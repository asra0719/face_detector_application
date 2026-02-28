// lib/core/error/failures.dart
abstract class AppFailure {
  final String message;
  const AppFailure(this.message);

  @override
  String toString() => message;
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure() : super('Connection timed out. Check ESP32 is on same network.');
}

class FaceNotFoundFailure extends AppFailure {
  const FaceNotFoundFailure() : super('No face detected. Please position your face in the frame.');
}

class FaceNotRecognizedFailure extends AppFailure {
  const FaceNotRecognizedFailure() : super('Face not recognized. Access denied.');
}

class LivenessFailure extends AppFailure {
  const LivenessFailure() : super('Liveness check failed. Please blink naturally.');
}

class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

class ModelLoadFailure extends AppFailure {
  const ModelLoadFailure() : super('Failed to load face recognition model.');
}

class NoEnrolledFacesFailure extends AppFailure {
  const NoEnrolledFacesFailure() : super('No faces enrolled. Please enroll at least one face.');
}
