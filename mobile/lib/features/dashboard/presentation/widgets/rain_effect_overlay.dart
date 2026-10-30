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
  final bool isHeavyRain;

  const RainEffectOverlay({
    super.key,
    required this.width,
    required this.height,
    this.dropCount = 45,
    this.isHeavyRain = false,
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

  @override
  void didUpdateWidget(covariant RainEffectOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isHeavyRain != widget.isHeavyRain) {
      _initDrops();
    }
  }

  void _initDrops() {
    _drops.clear();
    final count = widget.isHeavyRain ? 85 : widget.dropCount;
    for (int i = 0; i < count; i++) {
      _drops.add(RainDrop(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        length: widget.isHeavyRain
            ? (18.0 + _random.nextDouble() * 24.0)
            : (10.0 + _random.nextDouble() * 14.0),
        speed: widget.isHeavyRain
            ? (0.032 + _random.nextDouble() * 0.035)
            : (0.016 + _random.nextDouble() * 0.022),
        opacity: widget.isHeavyRain
            ? (0.35 + _random.nextDouble() * 0.45)
            : (0.20 + _random.nextDouble() * 0.35),
      ));
    }
  }

  void _updateDrops() {
    final slant = widget.isHeavyRain ? 0.35 : 0.18;
    for (var drop in _drops) {
      drop.y += drop.speed;
      drop.x -= drop.speed * slant; // wind slant
      if (drop.y > 1.0) {
        drop.y = -0.1;
        drop.x = _random.nextDouble() * 1.3;
      }
      if (drop.x < -0.1) {
        drop.x = 1.2;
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
          painter: _RainPainter(
            drops: _drops,
            isHeavyRain: widget.isHeavyRain,
          ),
        ),
      ),
    );
  }
}

class _RainPainter extends CustomPainter {
  final List<RainDrop> drops;
  final bool isHeavyRain;

  _RainPainter({
    required this.drops,
    this.isHeavyRain = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = isHeavyRain ? 1.8 : 1.2;

    for (final drop in drops) {
      final startX = drop.x * size.width;
      final startY = drop.y * size.height;
      final endX = startX - (isHeavyRain ? 4.0 : 2.0);
      final endY = startY + drop.length;

      paint.color = Colors.white.withValues(alpha: drop.opacity);
      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RainPainter oldDelegate) => true;
}

