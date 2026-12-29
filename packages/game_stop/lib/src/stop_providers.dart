import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

import 'stop_descriptor.dart';

final Provider<StopEngine> stopEngineProvider = Provider<StopEngine>(
  (ref) => StopEngine(random: ref.watch(randomizerProvider)),
);

/// Baralhos do Stop: cada "palavra" e um **nome de categoria** ("Fruta"),
/// nao uma resposta.
final AutoDisposeFutureProvider<List<WordDeck>> stopDecksProvider =
    FutureProvider.autoDispose<List<WordDeck>>(
  (ref) => ref.watch(decksForGameProvider(stopDescriptor.id).future),
);

/// Estado da partida corrente. `null` = nenhuma partida em andamento.
final NotifierProvider<StopController, StopState?> stopControllerProvider =
    NotifierProvider<StopController, StopState?>(StopController.new);

/// Fina camada sobre [StopEngine].
///
/// Guarda o estado atual, chama a transicao correspondente e publica o
/// resultado. Chamadas fora de ordem sao ignoradas em vez de quebrar a tela.
class StopController extends Notifier<StopState?> {
  WordDeck? _deck;

  @override
  StopState? build() => null;

  StopEngine get _engine => ref.read(stopEngineProvider);

  /// Deck da partida corrente — a proxima rodada usa o mesmo.
  WordDeck get _requireDeck {
    final deck = _deck;
    if (deck == null) {
      throw StateError('nenhuma partida iniciada');
    }
    return deck;
  }

  void start({required StopConfig config, required WordDeck deck}) {
    _deck = deck;
    state = _engine.start(config: config, deck: deck);
  }

  void startRound() {
    final current = state;
    if (current is StopReady) {
      state = _engine.startRound(current);
    }
  }

  void callStop() {
    final current = state;
    if (current is StopPlaying) {
      state = _engine.callStop(current);
    }
  }

  void timeUp() {
    final current = state;
    if (current is StopPlaying) {
      state = _engine.timeUp(current);
    }
  }

  void judge({required String playerId, required AnswerStatus status}) {
    final current = state;
    if (current is StopTallying) {
      state = _engine.judge(current, playerId: playerId, status: status);
    }
  }

  void nextRound() {
    final current = state;
    if (current is StopRoundResult) {
      state = _engine.nextRound(current, deck: _requireDeck);
    }
  }

  /// Recomeca com a mesma mesa e a mesma configuracao.
  void playAgain() {
    final current = state;
    if (current is StopGameOver) {
      state = _engine.start(config: current.config, deck: _requireDeck);
    }
  }

  /// Abandona a partida e volta para a tela de configuracao.
  void reset() {
    _deck = null;
    state = null;
  }
}
