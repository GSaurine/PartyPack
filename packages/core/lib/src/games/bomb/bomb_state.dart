import 'package:meta/meta.dart';

import '../../models/player.dart';
import 'bomb_config.dart';
import 'bomb_round.dart';

/// Estados possiveis de uma partida de Bomba-relogio.
///
/// `sealed` de proposito: o `switch` da pagina do jogo e exaustivo em tempo
/// de compilacao, entao um estado sem tela nao compila.
///
/// ```
/// BombReady  --startRound-->  BombPlaying
/// BombPlaying  --pass-->  BombPlaying          (troca de mao)
/// BombPlaying  --explode-->  BombExploded
/// BombExploded  --nextRound-->  BombReady | BombGameOver
/// ```
@immutable
sealed class BombState {
  const BombState({required this.config, required this.players});

  final BombConfig config;

  /// Placar corrente. Mesma ordem de [BombConfig.players].
  final List<Player> players;

  Player playerById(String id) => players.firstWhere(
        (p) => p.id == id,
        orElse: () => throw StateError('jogador "$id" nao esta na partida'),
      );
}

/// Categoria na tela, ninguem correndo ainda.
final class BombReady extends BombState {
  const BombReady({
    required super.config,
    required super.players,
    required this.round,
    required this.usedCategories,
  });

  final BombRound round;

  /// Categorias ja sorteadas nesta partida — evita repetir tema enquanto
  /// houver conteudo novo no baralho.
  final Set<String> usedCategories;

  Player get firstHolder => playerById(round.holderAt(0));

  bool get isLastRound => round.index + 1 >= config.roundsToPlay;
}

/// Pavio queimando. O celular circula.
final class BombPlaying extends BombState {
  const BombPlaying({
    required super.config,
    required super.players,
    required this.round,
    required this.usedCategories,
    required this.passes,
  });

  final BombRound round;
  final Set<String> usedCategories;

  /// Quantas vezes o celular ja trocou de mao nesta rodada.
  final int passes;

  Player get currentHolder => playerById(round.holderAt(passes));

  Player get nextHolder => playerById(round.holderAt(passes + 1));

  /// Duracao do pavio. A tela usa para armar o `Timer` e **nunca** para
  /// desenhar tempo restante: saber quanto falta acaba com o jogo.
  Duration get fuseDuration => round.fuseDuration!;
}

/// Estourou na mao de alguem. Pontos ja aplicados em [players].
final class BombExploded extends BombState {
  const BombExploded({
    required super.config,
    required super.players,
    required this.round,
    required this.usedCategories,
    required this.holderId,
    required this.points,
  });

  final BombRound round;
  final Set<String> usedCategories;

  /// Quem segurava o celular quando o pavio acabou.
  final String holderId;

  /// Pontos ganhos *nesta* rodada, por jogador. Quem estourou nao aparece.
  final Map<String, int> points;

  Player get holder => playerById(holderId);

  List<Player> get survivors =>
      players.where((p) => p.id != holderId).toList(growable: false);

  bool get isLastRound => round.index + 1 >= config.roundsToPlay;
}

/// Placar final.
final class BombGameOver extends BombState {
  const BombGameOver({
    required super.config,
    required super.players,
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
