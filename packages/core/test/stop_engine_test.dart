import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';
import 'stop_round_test.dart' show stopDeck;

StopConfig stopConfig({
  int playerCount = 3,
  int categoriesPerRound = 2,
  int roundsToPlay = 2,
}) =>
    StopConfig(
      players: testPlayers(playerCount),
      deckId: stopDeck.id,
      categoriesPerRound: categoriesPerRound,
      roundsToPlay: roundsToPlay,
    );

void main() {
  const engine = StopEngine(random: IdentityRandomizer());

  group('start', () {
    test('rejeita configuracao invalida', () {
      expect(
        () => engine.start(
          config: stopConfig(playerCount: 1),
          deck: stopDeck,
        ),
        throwsA(isA<StopConfigException>()),
      );
    });

    test('zera o placar e monta a primeira rodada', () {
      final ready = engine.start(config: stopConfig(), deck: stopDeck);

      expect(ready.round.letter, 'A');
      expect(ready.round.categories, ['Nome', 'Animal']);
      expect(ready.players.every((p) => p.score == 0), isTrue);
    });
  });

  group('conferencia', () {
    test('"Parou!" e o fim do tempo levam ao mesmo estado', () {
      final playing = engine.startRound(
        engine.start(config: stopConfig(), deck: stopDeck),
      );

      final stopped = engine.callStop(playing);
      final expired = engine.timeUp(playing);

      expect(stopped.categoryIndex, expired.categoryIndex);
      expect(stopped.playerIndex, expired.playerIndex);
      expect(stopped.currentCategory, 'Nome');
      expect(stopped.currentPlayer.id, 'p0');
    });

    test('percorre jogador por jogador e depois troca de categoria', () {
      var state = engine.callStop(
        engine.startRound(engine.start(config: stopConfig(), deck: stopDeck)),
      );

      final ordem = <String>[];
      StopState current = state;
      while (current is StopTallying) {
        ordem.add('${current.currentCategory}/${current.currentPlayer.id}');
        current = engine.judge(
          current,
          playerId: current.currentPlayer.id,
          status: AnswerStatus.valid,
        );
      }

      expect(ordem, [
        'Nome/p0',
        'Nome/p1',
        'Nome/p2',
        'Animal/p0',
        'Animal/p1',
        'Animal/p2',
      ]);
      expect(current, isA<StopRoundResult>());

      // O progresso caminha de 0 ate o total, sem pular.
      state = engine.callStop(
        engine.startRound(engine.start(config: stopConfig(), deck: stopDeck)),
      );
      expect(state.judgedCount, 0);
      expect(state.totalJudgments, 6);
    });

    test('julgar fora da vez e erro, nao ponto no jogador errado', () {
      final tallying = engine.callStop(
        engine.startRound(engine.start(config: stopConfig(), deck: stopDeck)),
      );

      expect(
        () => engine.judge(
          tallying,
          playerId: 'p2',
          status: AnswerStatus.valid,
        ),
        throwsStateError,
      );
    });

    test('a ultima resposta apura e aplica os pontos', () {
      var current = engine.callStop(
        engine.startRound(engine.start(config: stopConfig(), deck: stopDeck)),
      ) as StopState;

      // p0 acerta tudo, p1 repete tudo, p2 zera tudo.
      const porJogador = {
        'p0': AnswerStatus.valid,
        'p1': AnswerStatus.duplicate,
        'p2': AnswerStatus.invalid,
      };
      while (current is StopTallying) {
        final player = current.currentPlayer.id;
        current = engine.judge(
          current,
          playerId: player,
          status: porJogador[player]!,
        );
      }

      final result = current as StopRoundResult;
      expect(result.points, {'p0': 20, 'p1': 10, 'p2': 0});
      expect(result.playerById('p0').score, 20);
      expect(result.playerById('p1').score, 10);
      expect(result.playerById('p2').score, 0);
      expect(result.round.isFullyJudged(3), isTrue);
      expect(result.isLastRound, isFalse);
    });
  });

  group('nextRound', () {
    test('avanca a rodada mantendo o placar acumulado', () {
      final first = _playRound(
        engine,
        engine.start(config: stopConfig(roundsToPlay: 2), deck: stopDeck),
        AnswerStatus.valid,
      );
      expect(first.playerById('p0').score, 20);

      final next = engine.nextRound(first, deck: stopDeck);
      expect(next, isA<StopReady>());

      final ready = next as StopReady;
      expect(ready.round.index, 1);
      expect(ready.round.letter, 'B');
      expect(ready.round.categories, ['Cor', 'Fruta']);
      expect(ready.playerById('p0').score, 20, reason: 'placar acumula');
    });

    test('encerra a partida na ultima rodada', () {
      var result = _playRound(
        engine,
        engine.start(config: stopConfig(roundsToPlay: 2), deck: stopDeck),
        AnswerStatus.valid,
      );
      result = _playRound(
        engine,
        engine.nextRound(result, deck: stopDeck) as StopReady,
        AnswerStatus.duplicate,
      );

      final over = engine.nextRound(result, deck: stopDeck);
      expect(over, isA<StopGameOver>());

      final game = over as StopGameOver;
      expect(game.roundsPlayed, 2);
      expect(game.playerById('p0').score, 30, reason: '20 + 10');
      expect(game.winners, hasLength(3), reason: 'todos jogaram igual');
    });
  });
}

/// Joga uma rodada inteira com o mesmo veredito para todo mundo.
StopRoundResult _playRound(
  StopEngine engine,
  StopReady ready,
  AnswerStatus status,
) {
  StopState current = engine.callStop(engine.startRound(ready));
  while (current is StopTallying) {
    current = engine.judge(
      current,
      playerId: current.currentPlayer.id,
      status: status,
    );
  }
  return current as StopRoundResult;
}
