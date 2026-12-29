import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

BombConfig bombConfig({
  List<Player>? players,
  Duration fuseMin = const Duration(seconds: 20),
  Duration fuseMax = const Duration(seconds: 70),
  int roundsToPlay = 5,
}) =>
    BombConfig(
      players: players ?? testPlayers(4),
      deckId: 'bomb_teste',
      fuseMin: fuseMin,
      fuseMax: fuseMax,
      roundsToPlay: roundsToPlay,
    );

void main() {
  group('BombConfig.validate', () {
    test('mesa padrao e valida', () {
      expect(bombConfig().validate(), isEmpty);
      expect(bombConfig().isValid, isTrue);
    });

    test('recusa menos de 3 jogadores', () {
      expect(
        bombConfig(players: testPlayers(2)).validate(),
        contains(BombConfigError.tooFewPlayers),
      );
    });

    test('recusa ids duplicados', () {
      final config = bombConfig(
        players: const [
          Player(id: 'p0', name: 'Ana'),
          Player(id: 'p0', name: 'Bia'),
          Player(id: 'p2', name: 'Caio'),
        ],
      );
      expect(config.validate(), contains(BombConfigError.duplicatePlayerIds));
    });

    test('recusa nome em branco', () {
      final config = bombConfig(
        players: const [
          Player(id: 'p0', name: 'Ana'),
          Player(id: 'p1', name: '   '),
          Player(id: 'p2', name: 'Caio'),
        ],
      );
      expect(config.validate(), contains(BombConfigError.emptyPlayerName));
    });

    test('recusa pavio minimo curto demais', () {
      expect(
        bombConfig(fuseMin: const Duration(seconds: 5)).validate(),
        contains(BombConfigError.invalidFuseRange),
      );
    });

    test('recusa faixa de pavio invertida', () {
      final config = bombConfig(
        fuseMin: const Duration(seconds: 60),
        fuseMax: const Duration(seconds: 30),
      );
      expect(config.validate(), contains(BombConfigError.invalidFuseRange));
    });

    test('recusa faixa degenerada (min == max)', () {
      final config = bombConfig(
        fuseMin: const Duration(seconds: 30),
        fuseMax: const Duration(seconds: 30),
      );
      expect(config.validate(), contains(BombConfigError.invalidFuseRange));
    });

    test('recusa zero rodadas', () {
      expect(
        bombConfig(roundsToPlay: 0).validate(),
        contains(BombConfigError.invalidRoundCount),
      );
    });
  });
}
