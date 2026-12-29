import 'package:meta/meta.dart';

import '../../models/player.dart';
import 'spectrum_pair.dart';
import 'wavelength_config.dart';
import 'wavelength_round.dart';

/// Estados possiveis de uma partida de Wavelength.
///
/// ```
/// Dealing  --reveal-->  Revealing  --conceal-->  Guessing
/// Guessing  --submitGuess-->  RoundResult
/// RoundResult  --nextRound-->  Dealing | GameOver
/// ```
@immutable
sealed class WavelengthState {
  const WavelengthState({
    required this.config,
    required this.players,
    required this.round,
    required this.usedPairs,
  });

  final WavelengthConfig config;

  /// Placar corrente. Mesma ordem de [WavelengthConfig.players].
  final List<Player> players;

  final WavelengthRound round;

  /// Pares ja sorteados na partida — nenhum se repete enquanto houver
  /// espectro novo no baralho.
  final Set<String> usedPairs;

  SpectrumPair get pair => round.pair;

  Player get clueGiver => playerById(round.clueGiverId);

  Player playerById(String id) => players.firstWhere(
        (p) => p.id == id,
        orElse: () => throw StateError('jogador "$id" nao esta na partida'),
      );

  bool get isLastRound => round.index + 1 >= config.roundsToPlay;
}

/// "Passe o celular para quem vai dar a dica." Alvo ainda escondido.
final class WavelengthDealing extends WavelengthState {
  const WavelengthDealing({
    required super.config,
    required super.players,
    required super.round,
    required super.usedPairs,
  });
}

/// Alvo visivel — so enquanto o dedo esta na tela.
final class WavelengthRevealing extends WavelengthState {
  const WavelengthRevealing({
    required super.config,
    required super.players,
    required super.round,
    required super.usedPairs,
  });

  int get target => round.target;
}

/// A mesa discute e posiciona um unico palpite. Alvo escondido de novo.
final class WavelengthGuessing extends WavelengthState {
  const WavelengthGuessing({
    required super.config,
    required super.players,
    required super.round,
    required super.usedPairs,
  });
}

/// Alvo revelado, pontos ja aplicados em [players].
final class WavelengthRoundResult extends WavelengthState {
  const WavelengthRoundResult({
    required super.config,
    required super.players,
    required super.round,
    required super.usedPairs,
    required this.points,
  });

  /// Pontos ganhos *nesta* rodada, por jogador.
  final Map<String, int> points;

  int get target => round.target;

  int get guess => round.guess!;

  int get distance => round.distance!;

  /// Pontos que todo mundo levou — o bonus de alvo exato fica de fora.
  int get sharedPoints => points.values.reduce((a, b) => a < b ? a : b);

  bool get isBullseye => distance == 0;

  int pointsOf(String playerId) => points[playerId] ?? 0;
}

/// Placar final.
final class WavelengthGameOver extends WavelengthState {
  const WavelengthGameOver({
    required super.config,
    required super.players,
    required super.round,
    required super.usedPairs,
    required this.roundsPlayed,
  });

  final int roundsPlayed;

  List<Player> get finalStandings => standings(players);

  Player get winner => finalStandings.first;

  /// Num jogo cooperativo o normal e todo mundo empatar no topo.
  List<Player> get winners {
    final top = finalStandings.first.score;
    return finalStandings.where((p) => p.score == top).toList(growable: false);
  }

  /// Total da mesa: o placar que interessa quando todos jogam do mesmo lado.
  int get teamScore =>
      players.isEmpty ? 0 : players.map((p) => p.score).reduce((a, b) => a + b);
}
