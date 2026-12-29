import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

StopConfig stopConfig({
  List<Player>? players,
  int categoriesPerRound = 5,
  Duration roundDuration = const Duration(seconds: 90),
  int roundsToPlay = 4,
}) =>
    StopConfig(
      players: players ?? testPlayers(4),
      deckId: 'stop_classico',
      categoriesPerRound: categoriesPerRound,
      roundDuration: roundDuration,
      roundsToPlay: roundsToPlay,
    );

void main() {
  group('StopConfig.validate', () {
    test('mesa padrao e valida', () {
      expect(stopConfig().validate(), isEmpty);
      expect(stopConfig().isValid, isTrue);
    });

    test('dupla e o minimo jogavel', () {
      expect(stopConfig(players: testPlayers(2)).validate(), isEmpty);
      expect(
        stopConfig(players: testPlayers(1)).validate(),
        contains(StopConfigError.tooFewPlayers),
      );
    });

    test('recusa ids duplicados', () {
      final config = stopConfig(
        players: const [
          Player(id: 'p0', name: 'Ana'),
          Player(id: 'p0', name: 'Bia'),
        ],
      );
      expect(config.validate(), contains(StopConfigError.duplicatePlayerIds));
    });

    test('recusa nome em branco', () {
      final config = stopConfig(
        players: const [
          Player(id: 'p0', name: 'Ana'),
          Player(id: 'p1', name: '  '),
        ],
      );
      expect(config.validate(), contains(StopConfigError.emptyPlayerName));
    });

    test('recusa rodada sem categoria', () {
      expect(
        stopConfig(categoriesPerRound: 0).validate(),
        contains(StopConfigError.invalidCategoriesPerRound),
      );
    });

    test('recusa rodada curta demais', () {
      expect(
        stopConfig(roundDuration: const Duration(seconds: 20)).validate(),
        contains(StopConfigError.roundTooShort),
      );
    });

    test('recusa zero rodadas', () {
      expect(
        stopConfig(roundsToPlay: 0).validate(),
        contains(StopConfigError.invalidRoundCount),
      );
    });
  });
}
