// lib/shared/router/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/face_recognition/presentation/screens/scan_screen.dart';
import '../../features/enrollment/presentation/screens/enroll_screen.dart';
import '../../features/logs/presentation/screens/logs_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/auth/presentation/screens/admin_login_screen.dart';
import '../../features/home/home_screen.dart';

class AppRouter {
  AppRouter._();

  static final router = GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: '/scan',
        name: 'scan',
        builder: (_, __) => const ScanScreen(),
      ),
      GoRoute(
        path: '/admin-login',
        name: 'admin-login',
        builder: (context, state) {
          final destination = state.uri.queryParameters['destination'] ?? 'enroll';
          return AdminLoginScreen(destination: destination);
        },
      ),
      GoRoute(
        path: '/enroll',
        name: 'enroll',
        builder: (_, __) => const EnrollScreen(),
      ),
      GoRoute(
        path: '/logs',
        name: 'logs',
        builder: (_, __) => const LogsScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (_, __) => const SettingsScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri}')),
    ),
  );
}
