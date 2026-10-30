import 'dart:math';
import 'package:flutter/material.dart';

class RainDrop {
  double x;
  double y;
  double length;
  double speed;
  double opacity;

  RainDrop({
    required this.x,
    required this.y,
    required this.length,
    required this.speed,
    required this.opacity,
  });
}

class RainEffectOverlay extends StatefulWidget {
  final double width;
  final double height;
  final int dropCount;

  const RainEffectOverlay({
    super.key,
    required this.width,
    required this.height,
    this.dropCount = 45,
  });

  @override
  State<RainEffectOverlay> createState() => _RainEffectOverlayState();
}

class _RainEffectOverlayState extends State<RainEffectOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<RainDrop> _drops = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _initDrops();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..addListener(_updateDrops);
    _controller.repeat();
  }

  void _initDrops() {
    _drops.clear();
    for (int i = 0; i < widget.dropCount; i++) {
      _drops.add(RainDrop(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        length: 12.0 + _random.nextDouble() * 16.0,
        speed: 0.018 + _random.nextDouble() * 0.024,
        opacity: 0.25 + _random.nextDouble() * 0.45,
      ));
    }
  }

  void _updateDrops() {
    for (var drop in _drops) {
      drop.y += drop.speed;
      drop.x -= drop.speed * 0.2; // slight wind slant
      if (drop.y > 1.0) {
        drop.y = -0.1;
        drop.x = _random.nextDouble() * 1.2;
      }
      if (drop.x < -0.1) {
        drop.x = 1.1;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: CustomPaint(
          painter: _RainPainter(drops: _drops),
        ),
      ),
    );
  }
}

class _RainPainter extends CustomPainter {
  final List<RainDrop> drops;
  final Paint _paint = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 1.6;

  _RainPainter({required this.drops});

  @override
  void paint(Canvas canvas, Size size) {
    for (final drop in drops) {
      final startX = drop.x * size.width;
      final startY = drop.y * size.height;
      final endX = startX - 2.5;
      final endY = startY + drop.length;

      _paint.color = Colors.white.withValues(alpha: drop.opacity);
      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), _paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RainPainter oldDelegate) => true;
}

