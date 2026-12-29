import '../../models/player.dart';
import 'stop_config.dart';
import 'stop_round.dart';

/// Pontuacao do Stop, isolada da maquina de estados.
///
/// Regras (todas cobertas por teste):
///
/// * Resposta valida e unica: [StopConfig.uniqueAnswerPoints] (10 por padrao).
/// * Resposta valida repetida: [StopConfig.duplicateAnswerPoints] (5).
/// * Resposta invalida ou em branco: **0**.
///
/// Apurar e aplicar sao passos separados: [pointsFor] so calcula,
/// [applyPoints] mexe no placar. Um erro de soma aparece no teste da tabela,
/// sem precisar simular uma partida inteira.
abstract final class StopScoring {
  static int pointsForStatus(AnswerStatus status, StopConfig config) =>
      switch (status) {
        AnswerStatus.valid => config.uniqueAnswerPoints,
        AnswerStatus.duplicate => config.duplicateAnswerPoints,
        AnswerStatus.invalid => 0,
      };

  /// Pontos de uma categoria isolada, por jogador. Serve a tabela da tela de
  /// resultado tanto quanto ao total.
  static Map<String, int> pointsForCategory(
    StopRound round,
    StopConfig config,
    String category,
  ) {
    final byPlayer = round.judgments[category];
    if (byPlayer == null) return const {};
    return {
      for (final entry in byPlayer.entries)
        entry.key: pointsForStatus(entry.value, config),
    };
  }

  /// Total da rodada por jogador, somando todas as categorias.
  ///
  /// Quem nao pontuou em nada aparece com zero — a tabela da tela fica mais
  /// simples quando todo jogador tem uma linha.
  static Map<String, int> pointsFor(StopRound round, StopConfig config) {
    final total = <String, int>{
      for (final player in config.players) player.id: 0,
    };
    for (final category in round.categories) {
      pointsForCategory(round, config, category).forEach((playerId, points) {
        total.update(
          playerId,
          (value) => value + points,
          ifAbsent: () => points,
        );
      });
    }
    return total;
  }

  static List<Player> applyPoints(
    List<Player> players,
    Map<String, int> points,
  ) =>
      applyPointsTo(players, points);
}
