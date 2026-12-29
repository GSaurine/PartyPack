import 'package:meta/meta.dart';

import '../../models/player.dart';
import 'heads_up_config.dart';
import 'heads_up_turn.dart';

/// Estados de uma partida de Quem sou eu.
///
/// ```
/// Ready  --beginTurn-->  Playing  --tempo esgotado ou fila vazia-->  Review
/// Review --nextTurn-->  Ready | GameOver
/// ```
@immutable
sealed class HeadsUpState {
  const HeadsUpState({
    required this.config,
    required this.players,
    required this.turnIndex,
    required this.completedTurns,
    required this.usedWords,
  });

  final HeadsUpConfig config;

  /// Placar corrente, na ordem de [HeadsUpConfig.players].
  final List<Player> players;

  /// Turno corrente, 0-based, contando toda a partida.
  final int turnIndex;

  final List<HeadsUpTurn> completedTurns;

  /// Palavras ja usadas na partida — ninguem recebe a mesma duas vezes.
  final Set<String> usedWords;

  Player get currentPlayer => players[turnIndex % players.length];

  /// Rodada atual, 1-based: todos jogam uma vez por rodada.
  int get roundNumber => turnIndex ~/ players.length + 1;

  bool get isLastTurn => turnIndex + 1 >= config.totalTurns;

  Player playerById(String id) => players.firstWhere(
        (p) => p.id == id,
        orElse: () => throw StateError('jogador "$id" nao esta na partida'),
      );
}

/// "Ponha o celular na testa." Nenhuma palavra na tela ainda.
final class HeadsUpReady extends HeadsUpState {
  const HeadsUpReady({
    required super.config,
    required super.players,
    required super.turnIndex,
    required super.completedTurns,
    required super.usedWords,
  });
}

/// Turno em andamento: uma palavra na tela por vez.
final class HeadsUpPlaying extends HeadsUpState {
  const HeadsUpPlaying({
    required super.config,
    required super.players,
    required super.turnIndex,
    required super.completedTurns,
    required super.usedWords,
    required this.turn,
  });

  final HeadsUpTurn turn;

  String? get currentWord => turn.currentWord;

  int get answeredCount => turn.attempts.length;
}

/// Fim do turno: lista do que passou, com chance de corrigir um gesto lido
/// errado antes de fechar a pontuacao.
final class HeadsUpTurnReview extends HeadsUpState {
  const HeadsUpTurnReview({
    required super.config,
    required super.players,
    required super.turnIndex,
    required super.completedTurns,
    required super.usedWords,
    required this.turn,
  });

  final HeadsUpTurn turn;

  int get turnScore => turn.scoreFor(config);

  /// `true` quando o turno acabou porque o baralho esgotou, nao o cronometro.
  bool get finishedByExhaustion => turn.isExhausted;
}

/// Placar final.
final class HeadsUpGameOver extends HeadsUpState {
  const HeadsUpGameOver({
    required super.config,
    required super.players,
    required super.turnIndex,
    required super.completedTurns,
    required super.usedWords,
  });

  List<Player> get finalStandings => standings(players);

  List<Player> get winners {
    final top = finalStandings.first.score;
    return finalStandings.where((p) => p.score == top).toList(growable: false);
  }

  /// Todas as palavras acertadas na partida, para o resumo final.
  List<String> get allCorrectWords => [
        for (final turn in completedTurns)
          for (final attempt in turn.attempts)
            if (attempt.isCorrect) attempt.word,
      ];
}
