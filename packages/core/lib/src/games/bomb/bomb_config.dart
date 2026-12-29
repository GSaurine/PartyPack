import 'package:meta/meta.dart';

import '../../models/player.dart';

/// Motivos pelos quais uma partida de Bomba-relogio e recusada.
///
/// Enum em vez de string solta: a UI consegue traduzir cada caso e o teste
/// consegue afirmar exatamente qual regra falhou.
enum BombConfigError {
  tooFewPlayers,
  duplicatePlayerIds,
  emptyPlayerName,
  invalidFuseRange,
  invalidRoundCount,
}

class BombConfigException implements Exception {
  const BombConfigException(this.errors);

  final List<BombConfigError> errors;

  BombConfigError get first => errors.first;

  @override
  String toString() =>
      'BombConfigException(${errors.map((e) => e.name).join(', ')})';
}

@immutable
class BombConfig {
  const BombConfig({
    required this.players,
    required this.deckId,
    this.fuseMin = const Duration(seconds: 20),
    this.fuseMax = const Duration(seconds: 70),
    this.roundsToPlay = 5,
  });

  /// Com menos de 3 o celular volta rapido demais para a mesma mao e a
  /// brincadeira perde a graca.
  static const int minPlayers = 3;

  /// Abaixo disso nao da tempo de o celular sair da mao de quem comecou.
  static const Duration minFuse = Duration(seconds: 10);

  final List<Player> players;
  final String deckId;

  /// Faixa do pavio. A duracao real e sorteada dentro dela a cada rodada e
  /// nunca aparece na tela — e o que faz a bomba ser bomba.
  final Duration fuseMin;
  final Duration fuseMax;

  final int roundsToPlay;

  List<BombConfigError> validate() {
    final errors = <BombConfigError>[];

    if (players.length < minPlayers) {
      errors.add(BombConfigError.tooFewPlayers);
    }
    if (players.map((p) => p.id).toSet().length != players.length) {
      errors.add(BombConfigError.duplicatePlayerIds);
    }
    if (players.any((p) => p.name.trim().isEmpty)) {
      errors.add(BombConfigError.emptyPlayerName);
    }
    if (fuseMin < minFuse || fuseMin >= fuseMax) {
      errors.add(BombConfigError.invalidFuseRange);
    }
    if (roundsToPlay < 1) {
      errors.add(BombConfigError.invalidRoundCount);
    }
    return List.unmodifiable(errors);
  }

  bool get isValid => validate().isEmpty;

  BombConfig copyWith({
    List<Player>? players,
    String? deckId,
    Duration? fuseMin,
    Duration? fuseMax,
    int? roundsToPlay,
  }) =>
      BombConfig(
        players: players ?? this.players,
        deckId: deckId ?? this.deckId,
        fuseMin: fuseMin ?? this.fuseMin,
        fuseMax: fuseMax ?? this.fuseMax,
        roundsToPlay: roundsToPlay ?? this.roundsToPlay,
      );

  @override
  String toString() => 'BombConfig(${players.length} jogadores, '
      'pavio ${fuseMin.inSeconds}-${fuseMax.inSeconds}s, '
      '$roundsToPlay rodadas)';
}
