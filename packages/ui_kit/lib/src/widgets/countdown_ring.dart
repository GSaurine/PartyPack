import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../theme/party_theme.dart';

/// Anel de contagem regressiva com o tempo restante ao centro.
///
/// Recebe apenas [remaining] e [total] — quem conta o tempo e a tela, para que
/// este widget continue puro e facil de testar em qualquer instante.
class CountdownRing extends StatelessWidget {
  const CountdownRing({
    required this.remaining,
    required this.total,
    super.key,
    this.size = 220,
    this.strokeWidth = 14,
  });

  final Duration remaining;
  final Duration total;
  final double size;
  final double strokeWidth;

  /// Fracao restante, entre 0 e 1.
  double get progress {
    if (total.inMilliseconds <= 0) return 0;
    final value = remaining.inMilliseconds / total.inMilliseconds;
    return value.clamp(0.0, 1.0);
  }

  /// Vermelho nos ultimos 10 segundos: a mesa precisa perceber sem ler.
  bool get isUrgent => remaining.inSeconds <= 10;

  static String formatDuration(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final minutes = safe.inMinutes;
    final seconds = safe.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isUrgent ? PartyTheme.danger : scheme.primary;

    return SizedBox(
      width: size,
      height: size,
      child: Semantics(
        label: 'Tempo restante ${formatDuration(remaining)}',
        child: CustomPaint(
          painter: _RingPainter(
            progress: progress,
            color: color,
            trackColor: scheme.surfaceContainerHighest,
            strokeWidth: strokeWidth,
          ),
          child: Center(
            child: Text(
              formatDuration(remaining),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: color,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}
