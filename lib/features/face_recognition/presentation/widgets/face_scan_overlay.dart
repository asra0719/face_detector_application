// lib/features/face_recognition/presentation/widgets/face_scan_overlay.dart
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/face_recognition_provider.dart';

class FaceScanOverlay extends StatefulWidget {
  final FaceRecognitionState scanState;
  const FaceScanOverlay({super.key, required this.scanState});

  @override
  State<FaceScanOverlay> createState() => _FaceScanOverlayState();
}

class _FaceScanOverlayState extends State<FaceScanOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulseAnim;
  late final Animation<double> _scanLineAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _scanLineAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.linear));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _overlayColor {
    switch (widget.scanState.phase) {
      case ScanPhase.success: return AppColors.accent;
      case ScanPhase.denied: return AppColors.error;
      default: return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final ovalW = size.width * 0.75;
    final ovalH = ovalW * 1.25;
    final centerX = size.width / 2;
    final centerY = size.height * 0.42;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _OverlayPainter(
            ovalWidth: ovalW,
            ovalHeight: ovalH,
            centerX: centerX,
            centerY: centerY,
            color: _overlayColor,
            pulseValue: _pulseAnim.value,
            scanLineY: _scanLineAnim.value,
            phase: widget.scanState.phase,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final double ovalWidth, ovalHeight, centerX, centerY;
  final Color color;
  final double pulseValue, scanLineY;
  final ScanPhase phase;

  const _OverlayPainter({
    required this.ovalWidth, required this.ovalHeight,
    required this.centerX, required this.centerY,
    required this.color, required this.pulseValue,
    required this.scanLineY, required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ovalRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: ovalWidth * pulseValue,
      height: ovalHeight * pulseValue,
    );

    // Dark background with oval cutout
    final bgPaint = Paint()..color = Colors.black.withOpacity(0.55);
    final bgPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(bgPath, bgPaint);

    // Oval border
    final borderPaint = Paint()
      ..color = color.withOpacity(0.85)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawOval(ovalRect, borderPaint);

    // Corner accents
    _drawCornerAccents(canvas, ovalRect, color);

    // Scan line (only during detecting/liveness)
    if (phase == ScanPhase.detecting || phase == ScanPhase.livenessCheck) {
      final scanY = ovalRect.top + ovalRect.height * scanLineY;
      final scanPaint = Paint()
        ..shader = LinearGradient(
          colors: [Colors.transparent, color.withOpacity(0.6), Colors.transparent],
        ).createShader(Rect.fromLTRB(ovalRect.left, scanY, ovalRect.right, scanY + 2))
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      // Clip to oval
      canvas.save();
      canvas.clipPath(Path()..addOval(ovalRect));
      canvas.drawLine(Offset(ovalRect.left, scanY), Offset(ovalRect.right, scanY), scanPaint);
      canvas.restore();
    }

    // Success / Denied icon center
    if (phase == ScanPhase.success || phase == ScanPhase.denied) {
      final glowPaint = Paint()
        ..color = color.withOpacity(0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
      canvas.drawOval(ovalRect, glowPaint);
    }
  }

  void _drawCornerAccents(Canvas canvas, Rect oval, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 24.0;
    final corners = [
      oval.topLeft + const Offset(8, 0),
      oval.topRight + const Offset(-8, 0),
      oval.bottomLeft + const Offset(8, 0),
      oval.bottomRight + const Offset(-8, 0),
    ];
    // Top-left
    canvas.drawLine(corners[0], corners[0] + const Offset(len, 0), paint);
    canvas.drawLine(oval.topLeft + const Offset(0, 8), oval.topLeft + const Offset(0, 8 + len), paint);
    // Top-right
    canvas.drawLine(corners[1], corners[1] - const Offset(len, 0), paint);
    canvas.drawLine(oval.topRight + const Offset(0, 8), oval.topRight + const Offset(0, 8 + len), paint);
    // Bottom-left
    canvas.drawLine(corners[2], corners[2] + const Offset(len, 0), paint);
    canvas.drawLine(oval.bottomLeft - const Offset(0, 8), oval.bottomLeft - const Offset(0, 8 + len), paint);
    // Bottom-right
    canvas.drawLine(corners[3], corners[3] - const Offset(len, 0), paint);
    canvas.drawLine(oval.bottomRight - const Offset(0, 8), oval.bottomRight - const Offset(0, 8 + len), paint);
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.pulseValue != pulseValue ||
      old.scanLineY != scanLineY ||
      old.phase != phase ||
      old.color != color;
}
