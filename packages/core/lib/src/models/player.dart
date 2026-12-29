import 'package:meta/meta.dart';

/// Um participante da mesa.
///
/// Imutavel: pontuar devolve um novo [Player]. Isso mantem o estado do jogo
/// comparavel por valor, o que simplifica muito os testes.
@immutable
class Player {
  const Player({
    required this.id,
    required this.name,
    this.score = 0,
  });

  /// Identificador estavel. Nomes podem ser corrigidos no meio da partida
  /// sem quebrar as referencias de papel e voto.
  final String id;
  final String name;
  final int score;

  Player copyWith({String? name, int? score}) => Player(
        id: id,
        name: name ?? this.name,
        score: score ?? this.score,
      );

  Player addScore(int points) => copyWith(score: score + points);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Player &&
          other.id == id &&
          other.name == name &&
          other.score == score;

  @override
  int get hashCode => Object.hash(id, name, score);

  @override
  String toString() => 'Player($id, $name, score: $score)';
}

/// Ordena por pontuacao decrescente e, no empate, por nome.
List<Player> standings(List<Player> players) {
  final sorted = [...players];
  sorted.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.name.compareTo(b.name);
  });
  return List.unmodifiable(sorted);
}

/// Soma [points] ao placar, preservando a ordem dos jogadores.
///
/// Aceita valores negativos — e assim que uma revotacao desfaz os pontos de
/// um empate.
List<Player> applyPointsTo(List<Player> players, Map<String, int> points) => [
      for (final player in players) player.addScore(points[player.id] ?? 0),
    ];
