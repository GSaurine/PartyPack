import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

import 'bomb_descriptor.dart';

final Provider<BombEngine> bombEngineProvider = Provider<BombEngine>(
  (ref) => BombEngine(random: ref.watch(randomizerProvider)),
);

/// Baralhos escritos para a Bomba: cada "palavra" e um tema de rodada
/// ("Animais que voam"), nao uma resposta.
final AutoDisposeFutureProvider<List<WordDeck>> bombDecksProvider =
    FutureProvider.autoDispose<List<WordDeck>>(
  (ref) => ref.watch(decksForGameProvider(bombDescriptor.id).future),
);

/// Estado da partida corrente. `null` = nenhuma partida em andamento.
final NotifierProvider<BombController, BombState?> bombControllerProvider =
    NotifierProvider<BombController, BombState?>(BombController.new);

/// Fina camada sobre [BombEngine].
///
/// Guarda o estado atual, chama a transicao correspondente no engine e
/// publica o resultado. Chamadas fora de ordem sao ignoradas em vez de
/// quebrar a tela.
class BombController extends Notifier<BombState?> {
  WordDeck? _deck;

  @override
  BombState? build() => null;

  BombEngine get _engine => ref.read(bombEngineProvider);

  /// Deck da partida corrente — a proxima rodada usa o mesmo.
  WordDeck get _requireDeck {
    final deck = _deck;
    if (deck == null) {
      throw StateError('nenhuma partida iniciada');
    }
    return deck;
  }

  void start({required BombConfig config, required WordDeck deck}) {
    _deck = deck;
    state = _engine.start(config: config, deck: deck);
  }

  void startRound() {
    final current = state;
    if (current is BombReady) {
      state = _engine.startRound(current);
    }
  }

  void pass() {
    final current = state;
    if (current is BombPlaying) {
      state = _engine.pass(current);
    }
  }

  void explode() {
    final current = state;
    if (current is BombPlaying) {
      state = _engine.explode(current);
    }
  }

  void nextRound() {
    final current = state;
    if (current is BombExploded) {
      state = _engine.nextRound(current, deck: _requireDeck);
    }
  }

  /// Recomeca com a mesma mesa e a mesma configuracao.
  void playAgain() {
    final current = state;
    if (current is BombGameOver) {
      state = _engine.start(config: current.config, deck: _requireDeck);
    }
  }

  /// Abandona a partida e volta para a tela de configuracao.
  void reset() {
    _deck = null;
    state = null;
  }
}
