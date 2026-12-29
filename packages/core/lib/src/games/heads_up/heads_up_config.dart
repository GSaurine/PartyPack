import 'package:meta/meta.dart';

import '../../models/player.dart';

enum HeadsUpConfigError {
  noPlayers,
  duplicatePlayerIds,
  emptyPlayerName,
  roundTooShort,
  invalidTurnsPerPlayer,
  invalidWordsPerTurn,
}

class HeadsUpConfigException implements Exception {
  const HeadsUpConfigException(this.errors);

  final List<HeadsUpConfigError> errors;

  HeadsUpConfigError get first => errors.first;

  @override
  String toString() =>
      'HeadsUpConfigException(${errors.map((e) => e.name).join(', ')})';
}

@immutable
class HeadsUpConfig {
  const HeadsUpConfig({
    required this.players,
    required this.deckId,
    this.roundDuration = const Duration(seconds: 60),
    this.turnsPerPlayer = 1,
    this.maxWordsPerTurn = 40,
    this.passCostsPoint = false,
  });

  static const Duration minRoundDuration = Duration(seconds: 15);
  static const int maxTurnsPerPlayer = 5;

  /// Todo mundo joga um turno por rodada. Um jogador so tambem vale — da um
  /// modo treino perfeitamente jogavel.
  final List<Player> players;

  final String deckId;
  final Duration roundDuration;
  final int turnsPerPlayer;

  /// Teto de palavras sorteadas por turno. Existe para nao carregar o baralho
  /// inteiro na fila de um turno de 60 segundos.
  final int maxWordsPerTurn;

  /// Quando verdadeiro, cada palavra passada tira 1 ponto. Desligado por
  /// padrao: passar ja custa tempo, e punir duas vezes trava a brincadeira.
  final bool passCostsPoint;

  int get totalTurns => players.length * turnsPerPlayer;

  List<HeadsUpConfigError> validate() {
    final errors = <HeadsUpConfigError>[];
    if (players.isEmpty) {
      errors.add(HeadsUpConfigError.noPlayers);
    }
    if (players.map((p) => p.id).toSet().length != players.length) {
      errors.add(HeadsUpConfigError.duplicatePlayerIds);
    }
    if (players.any((p) => p.name.trim().isEmpty)) {
      errors.add(HeadsUpConfigError.emptyPlayerName);
    }
    if (roundDuration < minRoundDuration) {
      errors.add(HeadsUpConfigError.roundTooShort);
    }
    if (turnsPerPlayer < 1 || turnsPerPlayer > maxTurnsPerPlayer) {
      errors.add(HeadsUpConfigError.invalidTurnsPerPlayer);
    }
    if (maxWordsPerTurn < 1) {
      errors.add(HeadsUpConfigError.invalidWordsPerTurn);
    }
    return List.unmodifiable(errors);
  }

  bool get isValid => validate().isEmpty;

  HeadsUpConfig copyWith({
    List<Player>? players,
    String? deckId,
    Duration? roundDuration,
    int? turnsPerPlayer,
    int? maxWordsPerTurn,
    bool? passCostsPoint,
  }) =>
      HeadsUpConfig(
        players: players ?? this.players,
        deckId: deckId ?? this.deckId,
        roundDuration: roundDuration ?? this.roundDuration,
        turnsPerPlayer: turnsPerPlayer ?? this.turnsPerPlayer,
        maxWordsPerTurn: maxWordsPerTurn ?? this.maxWordsPerTurn,
        passCostsPoint: passCostsPoint ?? this.passCostsPoint,
      );

  @override
  String toString() => 'HeadsUpConfig(${players.length} jogadores, '
      '${roundDuration.inSeconds}s, $turnsPerPlayer turno(s) cada)';
}
