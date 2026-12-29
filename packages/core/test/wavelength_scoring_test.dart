import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('WavelengthScoring.pointsForDistance', () {
    test('a tabela inteira, incluindo os limites exatos', () {
      const esperado = {
        0: 4,
        3: 4,
        4: 3,
        6: 3,
        7: 2,
        12: 2,
        13: 1,
        20: 1,
        21: 0,
        100: 0,
      };
      esperado.forEach((distancia, pontos) {
        expect(
          WavelengthScoring.pointsForDistance(distancia),
          pontos,
          reason: 'distancia $distancia',
        );
      });
    });

    test('distancia negativa conta pelo modulo', () {
      expect(WavelengthScoring.pointsForDistance(-5), 3);
    });
  });

  group('WavelengthScoring.pointsFor', () {
    final players = testPlayers(3);

    test('a mesa inteira leva os mesmos pontos', () {
      final points = WavelengthScoring.pointsFor(
        players: players,
        distance: 8,
        clueGiverId: 'p1',
      );
      expect(points, {'p0': 2, 'p1': 2, 'p2': 2});
    });

    test('alvo exato da o bonus so para quem deu a dica', () {
      final points = WavelengthScoring.pointsFor(
        players: players,
        distance: 0,
        clueGiverId: 'p1',
      );
      expect(points, {
        'p0': 4,
        'p1': 4 + WavelengthScoring.bullseyeBonus,
        'p2': 4,
      });
    });

    test('quase-bullseye nao ganha bonus', () {
      final points = WavelengthScoring.pointsFor(
        players: players,
        distance: 1,
        clueGiverId: 'p1',
      );
      expect(points, {'p0': 4, 'p1': 4, 'p2': 4});
    });

    test('errar feio zera todo mundo', () {
      final points = WavelengthScoring.pointsFor(
        players: players,
        distance: 40,
        clueGiverId: 'p0',
      );
      expect(points.values, everyElement(0));
    });
  });
}
