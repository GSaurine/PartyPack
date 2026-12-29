import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/party_theme.dart';

/// Aneis que pulsam cada vez mais rapido conforme a rodada avanca.
///
/// A tensao e a unica coisa que a tela pode mostrar na Bomba-relogio: exibir
/// tempo restante acabaria com o jogo. Por isso o ritmo aqui depende **so**
/// do tempo decorrido — este widget nunca recebe a duracao do pavio e,
/// portanto, nao tem como entregar quanto falta.
class BombPulse extends StatefulWidget {
  const BombPulse({
    required this.elapsed,
    super.key,
    this.child,
    this.size = 240,
  });

  /// Quanto tempo a rodada ja dura.
  final Duration elapsed;

  /// Conteudo central, normalmente a categoria da rodada.
  final Widget? child;

  final double size;

  /// Periodo do pulso: 1,1s no inicio, 0,3s depois de um minuto e meio.
  ///
  /// Funcao pura de proposito — da para testar o ritmo sem bombear frames.
  static Duration periodFor(Duration elapsed) {
    final t = (elapsed.inMilliseconds / 90000).clamp(0.0, 1.0);
    return Duration(milliseconds: (1100 - 800 * t).round());
  }

  @override
  State<BombPulse> createState() => _BombPulseState();
}

class _BombPulseState extends State<BombPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: BombPulse.periodFor(widget.elapsed),
  )..repeat();

  @override
  void didUpdateWidget(BombPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    final period = BombPulse.periodFor(widget.elapsed);
    if (period != _controller.duration) {
      // Trocar a duracao no meio do ciclo mantem a fase, entao a aceleracao
      // e continua em vez de dar um solavanco a cada tique.
      _controller
        ..duration = period
        ..repeat(min: _controller.value, max: 1);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Encolhe para caber em vez de ser cortado: com o celular deitado
        // sobra bem menos altura do que o tamanho natural do pulso.
        var side = widget.size;
        if (constraints.maxWidth.isFinite) {
          side = math.min(side, constraints.maxWidth);
        }
        if (constraints.maxHeight.isFinite) {
          side = math.min(side, constraints.maxHeight);
        }

        return SizedBox(
          width: side,
          height: side,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => CustomPaint(
              painter: _PulsePainter(
                phase: _controller.value,
                color: PartyTheme.danger,
                trackColor: scheme.surfaceContainerHighest,
              ),
              child: child,
            ),
            child: Center(
              child: Padding(
                // Proporcional ao lado: um padding fixo engole o circulo
                // inteiro quando ele encolhe.
                padding: EdgeInsets.all(side * 0.14),
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PulsePainter extends CustomPainter {
  const _PulsePainter({
    required this.phase,
    required this.color,
    required this.trackColor,
  });

  /// Onde estamos no ciclo do pulso, entre 0 e 1.
  final double phase;
  final Color color;
  final Color trackColor;

  static const int _rings = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) / 2;
    final coreRadius = maxRadius * 0.42;

    canvas.drawCircle(
      center,
      coreRadius,
      Paint()..color = trackColor,
    );

    for (var i = 0; i < _rings; i++) {
      // Aneis defasados para a onda parecer continua.
      final t = (phase + i / _rings) % 1;
      canvas.drawCircle(
        center,
        coreRadius + (maxRadius - coreRadius) * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - t) + 1
          ..color = color.withValues(alpha: (1 - t) * 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) =>
      old.phase != phase || old.color != color || old.trackColor != trackColor;
}
