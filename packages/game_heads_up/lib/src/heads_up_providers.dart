import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

import 'heads_up_descriptor.dart';
import 'tilt_source.dart';

/// `true` onde existe acelerometro utilizavel. No navegador e no desktop o
/// jogo continua jogavel pelos toques na tela.
bool get supportsMotionSensors =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

final Provider<HeadsUpEngine> headsUpEngineProvider = Provider<HeadsUpEngine>(
  (ref) => HeadsUpEngine(random: ref.watch(randomizerProvider)),
);

/// Baralhos escritos para o Quem sou eu — nomes proprios e coisas que dao
/// para mimicar, nao temas amplos como os da Bomba.
final AutoDisposeFutureProvider<List<WordDeck>> headsUpDecksProvider =
    FutureProvider.autoDispose<List<WordDeck>>(
  (ref) => ref.watch(decksForGameProvider(headsUpDescriptor.id).future),
);

/// Como criar a fonte de gestos.
///
/// Uma fabrica, e nao a instancia pronta, de proposito: o stream do
/// acelerometro tem ciclo de vida curto e bem definido — nasce quando a tela
/// de turno abre e morre quando ela fecha. Um provider guardando a instancia
/// ou vazaria o sensor ligado pelo app inteiro, ou seria descartado no meio do
/// turno pelo `autoDispose`. Quem tem `initState`/`dispose` e a tela, entao a
/// tela e a dona.
///
/// Em teste, sobrescrever esta fabrica injeta gestos falsos sem plugin algum.
final Provider<TiltSource Function()> tiltSourceFactoryProvider =
    Provider<TiltSource Function()>(
  (ref) => supportsMotionSensors
      ? AccelerometerTiltSource.new
      : NoopTiltSource.new,
);

final NotifierProvider<HeadsUpController, HeadsUpState?>
    headsUpControllerProvider =
    NotifierProvider<HeadsUpController, HeadsUpState?>(
  HeadsUpController.new,
);

/// Fina camada sobre [HeadsUpEngine]: guarda o estado, delega a transicao.
class HeadsUpController extends Notifier<HeadsUpState?> {
  WordDeck? _deck;

  @override
  HeadsUpState? build() => null;

  HeadsUpEngine get _engine => ref.read(headsUpEngineProvider);

  WordDeck get _requireDeck {
    final deck = _deck;
    if (deck == null) {
      throw StateError('nenhuma partida iniciada');
    }
    return deck;
  }

  void start({required HeadsUpConfig config, required WordDeck deck}) {
    _deck = deck;
    state = _engine.start(config: config, deck: deck);
  }

  void beginTurn() {
    final current = state;
    if (current is HeadsUpReady) {
      state = _engine.beginTurn(current, deck: _requireDeck);
    }
  }

  void answer(WordOutcome outcome) {
    final current = state;
    if (current is HeadsUpPlaying) {
      state = _engine.answer(current, outcome);
    }
  }

  /// Cronometro zerou.
  void endTurn() {
    final current = state;
    if (current is HeadsUpPlaying) {
      state = _engine.endTurn(current);
    }
  }

  void flipAttempt(int index) {
    final current = state;
    if (current is HeadsUpTurnReview) {
      state = _engine.flipAttempt(current, index);
    }
  }

  void nextTurn() {
    final current = state;
    if (current is HeadsUpTurnReview) {
      state = _engine.nextTurn(current, deck: _requireDeck);
    }
  }

  void playAgain() {
    final current = state;
    if (current is HeadsUpGameOver) {
      state = _engine.start(config: current.config, deck: _requireDeck);
    }
  }

  void reset() {
    _deck = null;
    state = null;
  }
}
