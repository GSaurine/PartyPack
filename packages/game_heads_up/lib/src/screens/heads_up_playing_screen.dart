import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../heads_up_providers.dart';
import '../tilt_source.dart';

/// O turno em si: uma palavra grande na tela, cronometro correndo, e dois
/// jeitos de responder — inclinando o aparelho ou tocando a tela.
///
/// Os dois caminhos convergem em [_answer], entao o jogo se comporta igual com
/// ou sem acelerometro. O toque nao e so acessibilidade: e o que faz o jogo
/// funcionar no navegador, onde o portfolio vai ser aberto.
class HeadsUpPlayingScreen extends ConsumerStatefulWidget {
  const HeadsUpPlayingScreen({required this.state, super.key});

  final HeadsUpPlaying state;

  @override
  ConsumerState<HeadsUpPlayingScreen> createState() =>
      _HeadsUpPlayingScreenState();
}

class _HeadsUpPlayingScreenState extends ConsumerState<HeadsUpPlayingScreen> {
  static const Duration _feedbackDuration = Duration(milliseconds: 620);

  late final TiltSource _tilt;
  StreamSubscription<TiltGesture>? _gestures;

  Timer? _ticker;
  Timer? _feedbackTimer;
  late Duration _remaining;

  /// Resultado da carta anterior, exibido em tela cheia por um instante.
  ({String word, WordOutcome outcome})? _feedback;

  @override
  void initState() {
    super.initState();
    _remaining = widget.state.config.roundDuration;

    _tilt = ref.read(tiltSourceFactoryProvider)();
    _tilt.reset();
    _gestures = _tilt.gestures.listen((gesture) {
      _answer(
        gesture == TiltGesture.down ? WordOutcome.correct : WordOutcome.passed,
      );
    });

    // O jogo e feito para o celular deitado na testa.
    unawaited(
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _feedbackTimer?.cancel();
    unawaited(_gestures?.cancel() ?? Future<void>.value());
    unawaited(_tilt.dispose());
    unawaited(
      SystemChrome.setPreferredOrientations(DeviceOrientation.values),
    );
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    final next = _remaining - const Duration(seconds: 1);

    if (next <= Duration.zero) {
      _ticker?.cancel();
      setState(() => _remaining = Duration.zero);
      unawaited(HapticFeedback.heavyImpact());
      ref.read(headsUpControllerProvider.notifier).endTurn();
      return;
    }

    // Tique audivel nos ultimos segundos, sem depender de asset de audio.
    if (next.inSeconds <= 5) {
      unawaited(SystemSound.play(SystemSoundType.click));
    }
    setState(() => _remaining = next);
  }

  void _answer(WordOutcome outcome) {
    // Durante o feedback a carta ja mudou; ignorar evita respostas duplas.
    if (!mounted || _feedback != null || _remaining == Duration.zero) return;

    final word = widget.state.currentWord;
    if (word == null) return;

    unawaited(
      outcome == WordOutcome.correct
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.selectionClick(),
    );

    setState(() => _feedback = (word: word, outcome: outcome));
    ref.read(headsUpControllerProvider.notifier).answer(outcome);

    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(_feedbackDuration, () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final feedback = _feedback;
    if (feedback != null) {
      return _FeedbackOverlay(
        word: feedback.word,
        outcome: feedback.outcome,
      );
    }

    final theme = Theme.of(context);
    final state = widget.state;
    final isUrgent = _remaining.inSeconds <= 10;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Zonas de toque ocupam a tela inteira, atras do conteudo:
            // esquerda passa, direita acerta.
            Row(
              children: [
                Expanded(
                  child: _TapZone(
                    onTap: () => _answer(WordOutcome.passed),
                    icon: Icons.skip_next_rounded,
                    label: 'Passar',
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                Expanded(
                  child: _TapZone(
                    onTap: () => _answer(WordOutcome.correct),
                    icon: Icons.check_rounded,
                    label: 'Acertei',
                    color: PartyTheme.success.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            state.currentPlayer.name,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            '${state.turn.correctCount} '
                            'acerto${state.turn.correctCount == 1 ? '' : 's'}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: PartyTheme.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Spacing.lg,
                              ),
                              child: Text(
                                state.currentWord ?? '',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 76,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        CountdownRing.formatDuration(_remaining),
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isUrgent
                              ? PartyTheme.danger
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TapZone extends StatelessWidget {
  const _TapZone({
    required this.onTap,
    required this.icon,
    required this.label,
    required this.color,
  });

  final VoidCallback onTap;
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            color: color,
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.only(bottom: Spacing.md),
            child: Opacity(
              opacity: 0.45,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20),
                  Text(label, style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Tela cheia colorida entre uma carta e a proxima.
///
/// Serve para a mesa saber o que aconteceu sem ler nada — e para o jogador,
/// que nao consegue ver a propria tela, ouvir a reacao dos amigos.
class _FeedbackOverlay extends StatelessWidget {
  const _FeedbackOverlay({required this.word, required this.outcome});

  final String word;
  final WordOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final isCorrect = outcome == WordOutcome.correct;
    final background =
        isCorrect ? PartyTheme.success : Theme.of(context).colorScheme.tertiary;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isCorrect
                    ? Icons.check_circle_rounded
                    : Icons.skip_next_rounded,
                size: 64,
                color: Colors.white,
              ),
              const SizedBox(height: Spacing.md),
              Text(
                isCorrect ? 'Acertou!' : 'Passou',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: Spacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                child: Text(
                  word,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
