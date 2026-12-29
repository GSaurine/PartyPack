import 'package:meta/meta.dart';

import '../../models/player.dart';

/// Motivos pelos quais uma partida de Wavelength e recusada.
enum WavelengthConfigError {
  tooFewPlayers,
  duplicatePlayerIds,
  emptyPlayerName,
  invalidRoundCount,
}

class WavelengthConfigException implements Exception {
  const WavelengthConfigException(this.errors);

  final List<WavelengthConfigError> errors;

  WavelengthConfigError get first => errors.first;

  @override
  String toString() =>
      'WavelengthConfigException(${errors.map((e) => e.name).join(', ')})';
}

@immutable
class WavelengthConfig {
  const WavelengthConfig({
    required this.players,
    required this.deckId,
    this.roundsToPlay = 6,
  });

  /// Dois bastam: um da a dica, o outro chuta. Acima disso a mesa inteira
  /// discute o palpite — que e como o jogo fica melhor.
  static const int minPlayers = 2;

  final List<Player> players;
  final String deckId;
  final int roundsToPlay;

  List<WavelengthConfigError> validate() {
    final errors = <WavelengthConfigError>[];

    if (players.length < minPlayers) {
      errors.add(WavelengthConfigError.tooFewPlayers);
    }
    if (players.map((p) => p.id).toSet().length != players.length) {
      errors.add(WavelengthConfigError.duplicatePlayerIds);
    }
    if (players.any((p) => p.name.trim().isEmpty)) {
      errors.add(WavelengthConfigError.emptyPlayerName);
    }
    if (roundsToPlay < 1) {
      errors.add(WavelengthConfigError.invalidRoundCount);
    }
    return List.unmodifiable(errors);
  }

  bool get isValid => validate().isEmpty;

  WavelengthConfig copyWith({
    List<Player>? players,
    String? deckId,
    int? roundsToPlay,
  }) =>
      WavelengthConfig(
        players: players ?? this.players,
        deckId: deckId ?? this.deckId,
        roundsToPlay: roundsToPlay ?? this.roundsToPlay,
      );

  @override
  String toString() => 'WavelengthConfig(${players.length} jogadores, '
      '$roundsToPlay rodadas)';
}
