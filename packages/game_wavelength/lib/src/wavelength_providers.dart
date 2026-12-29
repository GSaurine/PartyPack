import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

import 'wavelength_descriptor.dart';

final Provider<WavelengthEngine> wavelengthEngineProvider =
    Provider<WavelengthEngine>(
  (ref) => WavelengthEngine(random: ref.watch(randomizerProvider)),
);

/// Baralhos do Wavelength: cada "palavra" e um par `"Esquerda;Direita"`.
final AutoDisposeFutureProvider<List<WordDeck>> wavelengthDecksProvider =
    FutureProvider.autoDispose<List<WordDeck>>(
  (ref) => ref.watch(decksForGameProvider(wavelengthDescriptor.id).future),
);

/// Estado da partida corrente. `null` = nenhuma partida em andamento.
final NotifierProvider<WavelengthController, WavelengthState?>
    wavelengthControllerProvider =
    NotifierProvider<WavelengthController, WavelengthState?>(
  WavelengthController.new,
);

/// Fina camada sobre [WavelengthEngine].
class WavelengthController extends Notifier<WavelengthState?> {
  WordDeck? _deck;

  @override
  WavelengthState? build() => null;

  WavelengthEngine get _engine => ref.read(wavelengthEngineProvider);

  /// Deck da partida corrente — a proxima rodada usa o mesmo.
  WordDeck get _requireDeck {
    final deck = _deck;
    if (deck == null) {
      throw StateError('nenhuma partida iniciada');
    }
    return deck;
  }

  void start({required WavelengthConfig config, required WordDeck deck}) {
    _deck = deck;
    state = _engine.start(config: config, deck: deck);
  }

  void reveal() {
    final current = state;
    if (current is WavelengthDealing) {
      state = _engine.reveal(current);
    }
  }

  void conceal() {
    final current = state;
    if (current is WavelengthRevealing) {
      state = _engine.conceal(current);
    }
  }

  void submitGuess(int guess) {
    final current = state;
    if (current is WavelengthGuessing) {
      state = _engine.submitGuess(current, guess);
    }
  }

  void nextRound() {
    final current = state;
    if (current is WavelengthRoundResult) {
      state = _engine.nextRound(current, deck: _requireDeck);
    }
  }

  /// Recomeca com a mesma mesa e a mesma configuracao.
  void playAgain() {
    final current = state;
    if (current is WavelengthGameOver) {
      state = _engine.start(config: current.config, deck: _requireDeck);
    }
  }

  /// Abandona a partida e volta para a tela de configuracao.
  void reset() {
    _deck = null;
    state = null;
  }
}
