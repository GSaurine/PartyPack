import 'package:meta/meta.dart';

import '../../models/player.dart';

/// Motivos pelos quais uma partida de Stop e recusada.
enum StopConfigError {
  tooFewPlayers,
  duplicatePlayerIds,
  emptyPlayerName,
  invalidCategoriesPerRound,
  roundTooShort,
  invalidRoundCount,
}

class StopConfigException implements Exception {
  const StopConfigException(this.errors);

  final List<StopConfigError> errors;

  StopConfigError get first => errors.first;

  @override
  String toString() =>
      'StopConfigException(${errors.map((e) => e.name).join(', ')})';
}

@immutable
class StopConfig {
  const StopConfig({
    required this.players,
    required this.deckId,
    this.categoriesPerRound = 5,
    this.roundDuration = const Duration(seconds: 90),
    this.roundsToPlay = 4,
    this.uniqueAnswerPoints = 10,
    this.duplicateAnswerPoints = 5,
  });

  /// Dois ja bastam: "repetida" so existe com mais gente, mas o jogo continua
  /// valendo como disputa direta.
  static const int minPlayers = 2;

  /// Abaixo disso ninguem termina de escrever.
  static const Duration minRoundDuration = Duration(seconds: 30);

  final List<Player> players;
  final String deckId;
  final int categoriesPerRound;

  /// Tempo maximo da rodada. Ao contrario do pavio da Bomba, este e visivel:
  /// aqui a pressao vem de ver o relogio andando.
  final Duration roundDuration;

  final int roundsToPlay;

  /// Resposta valida que so uma pessoa escreveu.
  final int uniqueAnswerPoints;

  /// Resposta valida que apareceu em mais de uma folha.
  final int duplicateAnswerPoints;

  List<StopConfigError> validate() {
    final errors = <StopConfigError>[];

    if (players.length < minPlayers) {
      errors.add(StopConfigError.tooFewPlayers);
    }
    if (players.map((p) => p.id).toSet().length != players.length) {
      errors.add(StopConfigError.duplicatePlayerIds);
    }
    if (players.any((p) => p.name.trim().isEmpty)) {
      errors.add(StopConfigError.emptyPlayerName);
    }
    if (categoriesPerRound < 1) {
      errors.add(StopConfigError.invalidCategoriesPerRound);
    }
    if (roundDuration < minRoundDuration) {
      errors.add(StopConfigError.roundTooShort);
    }
    if (roundsToPlay < 1) {
      errors.add(StopConfigError.invalidRoundCount);
    }
    return List.unmodifiable(errors);
  }

  bool get isValid => validate().isEmpty;

  StopConfig copyWith({
    List<Player>? players,
    String? deckId,
    int? categoriesPerRound,
    Duration? roundDuration,
    int? roundsToPlay,
    int? uniqueAnswerPoints,
    int? duplicateAnswerPoints,
  }) =>
      StopConfig(
        players: players ?? this.players,
        deckId: deckId ?? this.deckId,
        categoriesPerRound: categoriesPerRound ?? this.categoriesPerRound,
        roundDuration: roundDuration ?? this.roundDuration,
        roundsToPlay: roundsToPlay ?? this.roundsToPlay,
        uniqueAnswerPoints: uniqueAnswerPoints ?? this.uniqueAnswerPoints,
        duplicateAnswerPoints:
            duplicateAnswerPoints ?? this.duplicateAnswerPoints,
      );

  @override
  String toString() => 'StopConfig(${players.length} jogadores, '
      '$categoriesPerRound categorias, $roundsToPlay rodadas)';
}
