import 'package:meta/meta.dart';

import '../../models/player.dart';
import 'stop_config.dart';
import 'stop_round.dart';

/// Estados possiveis de uma partida de Stop / Adedonha.
///
/// ```
/// StopReady  --startRound-->  StopPlaying
/// StopPlaying  --callStop | timeUp-->  StopTallying
/// StopTallying  --judge-->  StopTallying          (uma resposta por vez)
/// StopTallying  --judge (ultima)-->  StopRoundResult
/// StopRoundResult  --nextRound-->  StopReady | StopGameOver
/// ```
@immutable
sealed class StopState {
  const StopState({
    required this.config,
    required this.players,
    required this.round,
    required this.usedLetters,
    required this.usedCategories,
  });

  final StopConfig config;

  /// Placar corrente. Mesma ordem de [StopConfig.players].
  final List<Player> players;

  final StopRound round;

  /// Letras e categorias ja sorteadas na partida — nenhuma se repete
  /// enquanto houver conteudo novo.
  final Set<String> usedLetters;
  final Set<String> usedCategories;

  Player playerById(String id) => players.firstWhere(
        (p) => p.id == id,
        orElse: () => throw StateError('jogador "$id" nao esta na partida'),
      );

  bool get isLastRound => round.index + 1 >= config.roundsToPlay;
}

/// Letra e categorias na tela, cronometro parado.
///
/// A letra nao e segredo de ninguem, entao aparece direto — nada de
/// "segure para ver" aqui.
final class StopReady extends StopState {
  const StopReady({
    required super.config,
    required super.players,
    required super.round,
    required super.usedLetters,
    required super.usedCategories,
  });
}

/// Cronometro rodando, mesa escrevendo no papel.
final class StopPlaying extends StopState {
  const StopPlaying({
    required super.config,
    required super.players,
    required super.round,
    required super.usedLetters,
    required super.usedCategories,
  });

  Duration get roundDuration => config.roundDuration;
}

/// Conferencia: uma categoria por vez, um jogador por vez.
final class StopTallying extends StopState {
  const StopTallying({
    required super.config,
    required super.players,
    required super.round,
    required super.usedLetters,
    required super.usedCategories,
    required this.categoryIndex,
    required this.playerIndex,
  });

  final int categoryIndex;
  final int playerIndex;

  String get currentCategory => round.categories[categoryIndex];

  Player get currentPlayer => players[playerIndex];

  /// Quantos vereditos ja foram dados, de quantos no total. A tela usa para a
  /// barra de progresso — a conferencia e a parte chata, e ver o fim ajuda.
  int get judgedCount => categoryIndex * players.length + playerIndex;

  int get totalJudgments => round.categories.length * players.length;
}

/// Rodada apurada, pontos ja aplicados em [players].
final class StopRoundResult extends StopState {
  const StopRoundResult({
    required super.config,
    required super.players,
    required super.round,
    required super.usedLetters,
    required super.usedCategories,
    required this.points,
  });

  /// Pontos ganhos *nesta* rodada, por jogador. Todo jogador tem uma entrada,
  /// mesmo zerada.
  final Map<String, int> points;

  int pointsOf(String playerId) => points[playerId] ?? 0;
}

/// Placar final.
final class StopGameOver extends StopState {
  const StopGameOver({
    required super.config,
    required super.players,
    required super.round,
    required super.usedLetters,
    required super.usedCategories,
    required this.roundsPlayed,
  });

  final int roundsPlayed;

  List<Player> get finalStandings => standings(players);

  Player get winner => finalStandings.first;

  /// Pode haver mais de um vencedor no topo.
  List<Player> get winners {
    final top = finalStandings.first.score;
    return finalStandings.where((p) => p.score == top).toList(growable: false);
  }
}
