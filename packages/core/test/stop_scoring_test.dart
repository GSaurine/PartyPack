import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const _players = [
  Player(id: 'p0', name: 'Ana'),
  Player(id: 'p1', name: 'Bia'),
];

const _config = StopConfig(players: _players, deckId: 'stop_classico');

/// Monta uma rodada ja julgada a partir de uma tabela categoria -> jogador.
StopRound judged(Map<String, Map<String, AnswerStatus>> table) {
  var round = StopRound(
    index: 0,
    letter: 'A',
    categories: table.keys.toList(growable: false),
  );
  table.forEach((category, byPlayer) {
    byPlayer.forEach((playerId, status) {
      round = round.withJudgment(
        category: category,
        playerId: playerId,
        status: status,
      );
    });
  });
  return round;
}

void main() {
  group('StopScoring.pointsForStatus', () {
    test('a tabela de pontos por veredito', () {
      expect(StopScoring.pointsForStatus(AnswerStatus.valid, _config), 10);
      expect(StopScoring.pointsForStatus(AnswerStatus.duplicate, _config), 5);
      expect(StopScoring.pointsForStatus(AnswerStatus.invalid, _config), 0);
    });

    test('respeita os pontos configurados', () {
      final custom = _config.copyWith(
        uniqueAnswerPoints: 20,
        duplicateAnswerPoints: 8,
      );
      expect(StopScoring.pointsForStatus(AnswerStatus.valid, custom), 20);
      expect(StopScoring.pointsForStatus(AnswerStatus.duplicate, custom), 8);
    });
  });

  group('StopScoring.pointsFor', () {
    test('soma as categorias por jogador', () {
      final round = judged({
        'Nome': {'p0': AnswerStatus.valid, 'p1': AnswerStatus.duplicate},
        'Animal': {'p0': AnswerStatus.duplicate, 'p1': AnswerStatus.invalid},
        'Cor': {'p0': AnswerStatus.invalid, 'p1': AnswerStatus.valid},
      });

      expect(StopScoring.pointsFor(round, _config), {'p0': 15, 'p1': 15});
    });

    test('quem zerou tudo aparece com zero, nao sumido', () {
      final round = judged({
        'Nome': {'p0': AnswerStatus.valid, 'p1': AnswerStatus.invalid},
      });

      expect(StopScoring.pointsFor(round, _config), {'p0': 10, 'p1': 0});
    });

    test('categoria ainda nao julgada nao vale ponto nenhum', () {
      final round = StopRound(
        index: 0,
        letter: 'A',
        categories: const ['Nome', 'Animal'],
      ).withJudgment(
        category: 'Nome',
        playerId: 'p0',
        status: AnswerStatus.valid,
      );

      expect(StopScoring.pointsFor(round, _config), {'p0': 10, 'p1': 0});
    });

    test('pointsForCategory isola uma coluna da tabela', () {
      final round = judged({
        'Nome': {'p0': AnswerStatus.valid, 'p1': AnswerStatus.duplicate},
        'Animal': {'p0': AnswerStatus.invalid, 'p1': AnswerStatus.valid},
      });

      expect(
        StopScoring.pointsForCategory(round, _config, 'Nome'),
        {'p0': 10, 'p1': 5},
      );
      expect(
        StopScoring.pointsForCategory(round, _config, 'Animal'),
        {'p0': 0, 'p1': 10},
      );
    });
  });

  group('StopScoring.applyPoints', () {
    test('soma ao placar preservando a ordem da mesa', () {
      final players = testPlayers(3);
      final updated = StopScoring.applyPoints(players, {'p1': 15});

      expect(updated.map((p) => p.id), players.map((p) => p.id));
      expect(updated[1].score, 15);
      expect(updated[0].score, 0);
    });
  });
}
