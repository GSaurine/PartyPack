import '../../models/player.dart';

/// Pontuacao da Bomba-relogio.
///
/// Quem segurava quando estourou fica com **+0**; todo o resto da mesa leva
/// **+1**. Nao ha placar negativo de proposito: perder a rodada ja e punicao
/// suficiente numa brincadeira de mesa.
abstract final class BombScoring {
  static const int survivorPoints = 1;

  /// Pontos *desta* rodada, por jogador. Quem estourou nao aparece no mapa.
  ///
  /// Nao aplica nada ao placar — quem faz isso e [applyPoints], para manter
  /// apuracao e placar separaveis nos testes.
  static Map<String, int> pointsFor(List<Player> players, String holderId) => {
        for (final player in players)
          if (player.id != holderId) player.id: survivorPoints,
      };

  static List<Player> applyPoints(
    List<Player> players,
    Map<String, int> points,
  ) =>
      applyPointsTo(players, points);
}
