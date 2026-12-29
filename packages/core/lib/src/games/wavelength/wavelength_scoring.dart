import '../../models/player.dart';

/// Pontuacao do Wavelength.
///
/// O jogo e cooperativo: os pontos da tabela vao para **todos** os jogadores,
/// a mesa inteira ganha ou erra junto.
///
/// | Distancia | Pontos |
/// |---|---|
/// | <= 3 | 4 (bullseye) |
/// | <= 6 | 3 |
/// | <= 12 | 2 |
/// | <= 20 | 1 |
/// | > 20 | 0 |
///
/// Acertar o alvo exato ainda rende [bullseyeBonus] so para quem deu a dica —
/// um bonus isolado, testado separado da tabela principal.
abstract final class WavelengthScoring {
  static const int bullseyeBonus = 1;

  static int pointsForDistance(int distance) {
    final d = distance.abs();
    if (d <= 3) return 4;
    if (d <= 6) return 3;
    if (d <= 12) return 2;
    if (d <= 20) return 1;
    return 0;
  }

  /// Pontos da rodada por jogador: a tabela para todo mundo, mais o bonus de
  /// alvo exato para quem deu a dica.
  static Map<String, int> pointsFor({
    required List<Player> players,
    required int distance,
    required String clueGiverId,
  }) {
    final shared = pointsForDistance(distance);
    return {
      for (final player in players)
        player.id: shared +
            (distance == 0 && player.id == clueGiverId ? bullseyeBonus : 0),
    };
  }

  static List<Player> applyPoints(
    List<Player> players,
    Map<String, int> points,
  ) =>
      applyPointsTo(players, points);
}
