import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Mostra [revealed] apenas enquanto o dedo estiver na tela.
///
/// E o detalhe de UX que faz um segredo funcionar numa mesa de verdade:
/// soltou, escondeu. Ninguem consegue espiar por cima do ombro depois que o
/// dono do celular tira a mao.
///
/// Usa [Listener] em vez de `GestureDetector` de proposito — eventos crus de
/// ponteiro nao disputam a arena de gestos, entao o conteudo nunca fica preso
/// visivel porque um scroll roubou o gesto.
class HoldToReveal extends StatefulWidget {
  const HoldToReveal({
    required this.hidden,
    required this.revealed,
    super.key,
    this.onRevealStart,
    this.onRevealEnd,
    this.enabled = true,
    this.fadeDuration = const Duration(milliseconds: 140),
  });

  /// O que aparece com o dedo fora da tela.
  final Widget hidden;

  /// O que aparece enquanto o dedo esta pressionado.
  final Widget revealed;

  final VoidCallback? onRevealStart;
  final VoidCallback? onRevealEnd;
  final bool enabled;
  final Duration fadeDuration;

  @override
  State<HoldToReveal> createState() => _HoldToRevealState();
}

class _HoldToRevealState extends State<HoldToReveal> {
  bool _isRevealed = false;

  void _start(PointerDownEvent _) {
    if (!widget.enabled || _isRevealed) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _isRevealed = true);
    widget.onRevealStart?.call();
  }

  void _stop([PointerEvent? _]) {
    if (!_isRevealed) return;
    setState(() => _isRevealed = false);
    widget.onRevealEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _start,
      onPointerUp: _stop,
      onPointerCancel: _stop,
      child: Semantics(
        button: true,
        label: 'Segure para ver seu papel',
        child: AnimatedSwitcher(
          duration: widget.fadeDuration,
          child: KeyedSubtree(
            key: ValueKey(_isRevealed),
            child: _isRevealed ? widget.revealed : widget.hidden,
          ),
        ),
      ),
    );
  }
}
