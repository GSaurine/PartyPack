import '../../models/player.dart';
import '../../models/word_deck.dart';
import '../../random/randomizer.dart';
import 'spectrum_pair.dart';
import 'wavelength_config.dart';
import 'wavelength_round.dart';
import 'wavelength_scoring.dart';
import 'wavelength_state.dart';

/// Transicoes de uma partida de Wavelength.
///
/// Sem estado interno, como os outros engines: recebe um [WavelengthState] e
/// devolve o proximo.
class WavelengthEngine {
  const WavelengthEngine({required Randomizer random}) : _random = random;

  final Randomizer _random;

  /// Alvo minimo e maximo da escala 0-100.
  ///
  /// Os extremos ficam de fora porque uma dica para "0" ou "100" e sempre a
  /// mesma piada — e uma rodada sem graca.
  static const int minTarget = 5;
  static const int maxTarget = 95;

  WavelengthDealing start({
    required WavelengthConfig config,
    required WordDeck deck,
  }) {
    final errors = config.validate();
    if (errors.isNotEmpty) {
      throw WavelengthConfigException(errors);
    }
    if (deck.words.isEmpty) {
      throw ArgumentError.value(deck, 'deck', 'baralho sem espectros');
    }
    // Zera o placar: iniciar uma partida nao herda pontos de outra.
    final players = [
      for (final player in config.players) player.copyWith(score: 0),
    ];
    return _deal(
      config: config,
      players: players,
      deck: deck,
      index: 0,
      clueGiverId: players.first.id,
      used: const {},
    );
  }

  /// Dedo na tela: o alvo aparece.
  WavelengthRevealing reveal(WavelengthDealing state) => WavelengthRevealing(
        config: state.config,
        players: state.players,
        round: state.round,
        usedPairs: state.usedPairs,
      );

  /// Soltou: o alvo some e a mesa passa a palpitar.
  WavelengthGuessing conceal(WavelengthRevealing state) => WavelengthGuessing(
        config: state.config,
        players: state.players,
        round: state.round,
        usedPairs: state.usedPairs,
      );

  /// A mesa confirmou o palpite: revela o alvo, pontua e aplica.
  WavelengthRoundResult submitGuess(WavelengthGuessing state, int guess) {
    if (guess < 0 || guess > 100) {
      throw ArgumentError.value(guess, 'guess', 'palpite fora da escala 0-100');
    }
    final round = state.round.withGuess(guess);
    final points = WavelengthScoring.pointsFor(
      players: state.players,
      distance: round.distance!,
      clueGiverId: round.clueGiverId,
    );

    return WavelengthRoundResult(
      config: state.config,
      players: WavelengthScoring.applyPoints(state.players, points),
      round: round,
      usedPairs: state.usedPairs,
      points: points,
    );
  }

  /// Proxima rodada, ou fim de jogo. A dica gira pela mesa em ordem fixa.
  WavelengthState nextRound(
    WavelengthRoundResult state, {
    required WordDeck deck,
  }) {
    final nextIndex = state.round.index + 1;
    if (nextIndex >= state.config.roundsToPlay) {
      return WavelengthGameOver(
        config: state.config,
        players: state.players,
        round: state.round,
        usedPairs: state.usedPairs,
        roundsPlayed: state.config.roundsToPlay,
      );
    }

    final players = state.players;
    return _deal(
      config: state.config,
      players: players,
      deck: deck,
      index: nextIndex,
      clueGiverId: players[nextIndex % players.length].id,
      used: state.usedPairs,
    );
  }

  /// Sorteia espectro e alvo da rodada.
  ///
  /// Pares ja usados sao evitados; esgotado o baralho, o ciclo recomeca —
  /// mesmo compromisso do `usedWords` do Quem sou eu.
  WavelengthDealing _deal({
    required WavelengthConfig config,
    required List<Player> players,
    required WordDeck deck,
    required int index,
    required String clueGiverId,
    required Set<String> used,
  }) {
    var pool = deck.words.where((w) => !used.contains(w)).toList();
    var carried = used;
    if (pool.isEmpty) {
      pool = [...deck.words];
      carried = const {};
    }
    final raw = _random.pick(pool);

    return WavelengthDealing(
      config: config,
      players: players,
      round: WavelengthRound(
        index: index,
        pair: SpectrumPair.parse(raw),
        target: minTarget + _random.nextInt(maxTarget - minTarget + 1),
        clueGiverId: clueGiverId,
      ),
      usedPairs: {...carried, raw},
    );
  }
}
