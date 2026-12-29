import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

WavelengthConfig wavelengthConfig({
  List<Player>? players,
  int roundsToPlay = 6,
}) =>
    WavelengthConfig(
      players: players ?? testPlayers(3),
      deckId: 'wl_classico',
      roundsToPlay: roundsToPlay,
    );

void main() {
  group('WavelengthConfig.validate', () {
    test('mesa padrao e valida', () {
      expect(wavelengthConfig().validate(), isEmpty);
      expect(wavelengthConfig().isValid, isTrue);
    });

    test('dupla e o minimo jogavel', () {
      expect(wavelengthConfig(players: testPlayers(2)).validate(), isEmpty);
      expect(
        wavelengthConfig(players: testPlayers(1)).validate(),
        contains(WavelengthConfigError.tooFewPlayers),
      );
    });

    test('recusa ids duplicados', () {
      final config = wavelengthConfig(
        players: const [
          Player(id: 'p0', name: 'Ana'),
          Player(id: 'p0', name: 'Bia'),
        ],
      );
      expect(
        config.validate(),
        contains(WavelengthConfigError.duplicatePlayerIds),
      );
    });

    test('recusa nome em branco', () {
      final config = wavelengthConfig(
        players: const [
          Player(id: 'p0', name: 'Ana'),
          Player(id: 'p1', name: ' '),
        ],
      );
      expect(
        config.validate(),
        contains(WavelengthConfigError.emptyPlayerName),
      );
    });

    test('recusa zero rodadas', () {
      expect(
        wavelengthConfig(roundsToPlay: 0).validate(),
        contains(WavelengthConfigError.invalidRoundCount),
      );
    });
  });
}
