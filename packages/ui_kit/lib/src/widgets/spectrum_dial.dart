import 'package:flutter/material.dart';

import '../theme/party_theme.dart';

/// A barra do Wavelength: um espectro entre dois extremos, com marcadores
/// opcionais de alvo e de palpite.
///
/// O mesmo widget serve as tres telas do jogo — revelacao (so [target]),
/// palpite (so [guess], arrastavel) e resultado (os dois lado a lado) —, e e
/// justamente por isso que ele nao decide nada: quem passa [target] e a tela
/// que tem direito de mostrar o alvo.
class SpectrumDial extends StatelessWidget {
  const SpectrumDial({
    required this.left,
    required this.right,
    super.key,
    this.target,
    this.guess,
    this.onGuessChanged,
    this.height = 96,
  });

  /// Rotulos dos extremos, ex. "Frio" e "Quente".
  final String left;
  final String right;

  /// Posicao do alvo, 0-100. `null` esconde o alvo.
  final int? target;

  /// Posicao do palpite, 0-100. `null` esconde o palpite.
  final int? guess;

  /// Quando informado, o palpite vira arrastavel.
  final ValueChanged<int>? onGuessChanged;

  final double height;

  bool get _isInteractive => onGuessChanged != null;

  void _updateFromDx(double dx, double width) {
    if (width <= 0) return;
    final value = (dx / width * 100).round().clamp(0, 100);
    if (value != guess) {
      onGuessChanged!(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                left,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Flexible(
              child: Text(
                right,
                textAlign: TextAlign.right,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: Spacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _isInteractive
                  ? (details) => _updateFromDx(details.localPosition.dx, width)
                  : null,
              onHorizontalDragUpdate: _isInteractive
                  ? (details) => _updateFromDx(details.localPosition.dx, width)
                  : null,
              child: SizedBox(
                height: height,
                child: Semantics(
                  slider: _isInteractive,
                  label: '$left a $right',
                  value: guess == null ? null : '$guess de 100',
                  child: CustomPaint(
                    painter: _SpectrumPainter(
                      target: target,
                      guess: guess,
                      trackColor: theme.colorScheme.surfaceContainerHighest,
                      guessColor: theme.colorScheme.primary,
                      targetColor: PartyTheme.success,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  const _SpectrumPainter({
    required this.target,
    required this.guess,
    required this.trackColor,
    required this.guessColor,
    required this.targetColor,
  });

  final int? target;
  final int? guess;
  final Color trackColor;
  final Color guessColor;
  final Color targetColor;

  static const double _trackHeight = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final track = Rect.fromLTWH(
      0,
      centerY - _trackHeight / 2,
      size.width,
      _trackHeight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, const Radius.circular(_trackHeight / 2)),
      Paint()..color = trackColor,
    );

    // O alvo e uma faixa, nao um risco: a pontuacao tambem premia chegar
    // perto, e a faixa mostra isso sem precisar de legenda.
    if (target != null) {
      final band = Rect.fromCenter(
        center: Offset(size.width * target! / 100, centerY),
        width: size.width * 0.12,
        height: _trackHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, const Radius.circular(_trackHeight / 2)),
        Paint()..color = targetColor.withValues(alpha: 0.35),
      );
      _drawMarker(canvas, size, target!, targetColor);
    }

    if (guess != null) {
      _drawMarker(canvas, size, guess!, guessColor);
    }
  }

  void _drawMarker(Canvas canvas, Size size, int value, Color color) {
    final x = size.width * value / 100;
    final centerY = size.height / 2;

    canvas.drawLine(
      Offset(x, centerY - size.height / 2 + 4),
      Offset(x, centerY + size.height / 2 - 4),
      Paint()
        ..color = color
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(x, centerY), 10, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SpectrumPainter old) =>
      old.target != target ||
      old.guess != guess ||
      old.trackColor != trackColor ||
      old.guessColor != guessColor ||
      old.targetColor != targetColor;
}
