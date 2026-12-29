import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const headsUpDeck = WordDeck(
  id: 'animais_hu',
  gameId: 'heads_up',
  locale: 'pt_BR',
  category: 'Animais',
  difficulty: DeckDifficulty.easy,
  words: ['elefante', 'pinguim', 'tubarao', 'girafa', 'morcego', 'polvo'],
);

HeadsUpConfig headsUpConfig({
  int playerCount = 3,
  int turnsPerPlayer = 1,
  int maxWordsPerTurn = 40,
  bool passCostsPoint = false,
}) =>
    HeadsUpConfig(
      players: testPlayers(playerCount),
      deckId: headsUpDeck.id,
      turnsPerPlayer: turnsPerPlayer,
      maxWordsPerTurn: maxWordsPerTurn,
      passCostsPoint: passCostsPoint,
    );

void main() {
  // IdentityRandomizer preserva a ordem do deck: a fila e sempre
  // elefante, pinguim, tubarao, girafa, morcego, polvo.
  const engine = HeadsUpEngine(random: IdentityRandomizer());

  group('configuracao', () {
    test('mesa de um jogador so e valida (modo treino)', () {
      expect(headsUpConfig(playerCount: 1).validate(), isEmpty);
    });

    test('recusa mesa vazia', () {
      final config = HeadsUpConfig(players: const [], deckId: 'x');
      expect(config.validate(), contains(HeadsUpConfigError.noPlayers));
    });

    test('recusa rodada curta demais', () {
      final config = headsUpConfig()
          .copyWith(roundDuration: const Duration(seconds: 5));
      expect(config.validate(), contains(HeadsUpConfigError.roundTooShort));
    });

    test('recusa turnos por jogador fora da faixa', () {
      expect(
        headsUpConfig(turnsPerPlayer: 0).validate(),
        contains(HeadsUpConfigError.invalidTurnsPerPlayer),
      );
      expect(
        headsUpConfig(turnsPerPlayer: 99).validate(),
        contains(HeadsUpConfigError.invalidTurnsPerPlayer),
      );
    });

    test('totalTurns multiplica jogadores por turnos', () {
      expect(headsUpConfig(playerCount: 4, turnsPerPlayer: 2).totalTurns, 8);
    });

    test('start recusa configuracao invalida', () {
      expect(
        () => engine.start(
          config: HeadsUpConfig(players: const [], deckId: 'x'),
          deck: headsUpDeck,
        ),
        throwsA(isA<HeadsUpConfigException>()),
      );
    });
  });

  group('turno', () {
    HeadsUpPlaying openTurn({int maxWords = 40}) => engine.beginTurn(
          engine.start(
            config: headsUpConfig(maxWordsPerTurn: maxWords),
            deck: headsUpDeck,
          ),
          deck: headsUpDeck,
        );

    test('a partida abre pronta para o primeiro jogador', () {
      final ready = engine.start(config: headsUpConfig(), deck: headsUpDeck);
      expect(ready.currentPlayer.id, 'p0');
      expect(ready.roundNumber, 1);
      expect(ready.turnIndex, 0);
      expect(ready.isLastTurn, isFalse);
    });

    test('beginTurn poe a primeira palavra na tela', () {
      final playing = openTurn();
      expect(playing.currentWord, 'elefante');
      expect(playing.answeredCount, 0);
      expect(playing.turn.playerId, 'p0');
    });

    test('a fila respeita maxWordsPerTurn', () {
      expect(openTurn(maxWords: 3).turn.queue, hasLength(3));
    });

    test('acertar avanca para a proxima palavra', () {
      final next = engine.answer(openTurn(), WordOutcome.correct);
      expect(next, isA<HeadsUpPlaying>());

      final playing = next as HeadsUpPlaying;
      expect(playing.currentWord, 'pinguim');
      expect(playing.turn.correctCount, 1);
      expect(playing.usedWords, contains('elefante'));
    });

    test('passar tambem avanca, mas nao pontua', () {
      final playing =
          engine.answer(openTurn(), WordOutcome.passed) as HeadsUpPlaying;
      expect(playing.currentWord, 'pinguim');
      expect(playing.turn.correctCount, 0);
      expect(playing.turn.passedCount, 1);
    });

    test('zerar a fila encerra o turno sozinho', () {
      HeadsUpState current = openTurn(maxWords: 2);
      current = engine.answer(current as HeadsUpPlaying, WordOutcome.correct);
      current = engine.answer(current as HeadsUpPlaying, WordOutcome.correct);

      expect(current, isA<HeadsUpTurnReview>());
      final review = current as HeadsUpTurnReview;
      expect(review.finishedByExhaustion, isTrue);
      expect(review.turnScore, 2);
    });

    test('tempo esgotado encerra o turno e a palavra da tela nao conta', () {
      final playing =
          engine.answer(openTurn(), WordOutcome.correct) as HeadsUpPlaying;
      final review = engine.endTurn(playing);

      expect(review.turn.attempts, hasLength(1));
      expect(review.turn.currentWord, 'pinguim', reason: 'ficou na fila');
      expect(review.turnScore, 1);
      expect(review.finishedByExhaustion, isFalse);
    });

    test('turno de uma palavra so vai direto para a revisao', () {
      final current =
          engine.answer(openTurn(maxWords: 1), WordOutcome.correct);
      expect(current, isA<HeadsUpTurnReview>());
      expect((current as HeadsUpTurnReview).turnScore, 1);
    });
  });

  group('revisao e pontuacao', () {
    HeadsUpTurnReview reviewWith(List<WordOutcome> outcomes, {
      bool passCostsPoint = false,
    }) {
      HeadsUpState current = engine.beginTurn(
        engine.start(
          config: headsUpConfig(
            maxWordsPerTurn: outcomes.length,
            passCostsPoint: passCostsPoint,
          ),
          deck: headsUpDeck,
        ),
        deck: headsUpDeck,
      );
      for (final outcome in outcomes) {
        current = engine.answer(current as HeadsUpPlaying, outcome);
      }
      return current as HeadsUpTurnReview;
    }

    test('pontua um ponto por acerto', () {
      final review = reviewWith([
        WordOutcome.correct,
        WordOutcome.passed,
        WordOutcome.correct,
      ]);
      expect(review.turnScore, 2);
    });

    test('com passCostsPoint, cada passe tira um ponto', () {
      final review = reviewWith(
        [WordOutcome.correct, WordOutcome.passed, WordOutcome.passed],
        passCostsPoint: true,
      );
      expect(review.turnScore, -1);
    });

    test('corrigir um gesto lido errado muda a pontuacao', () {
      final review = reviewWith([WordOutcome.correct, WordOutcome.passed]);
      expect(review.turnScore, 1);

      final fixed = engine.flipAttempt(review, 1);
      expect(fixed.turnScore, 2);
      expect(fixed.turn.attempts[1].isCorrect, isTrue);
      expect(fixed.turn.attempts[1].word, 'pinguim');
    });

    test('corrigir duas vezes volta ao original', () {
      final review = reviewWith([WordOutcome.correct]);
      final flipped = engine.flipAttempt(review, 0);
      final back = engine.flipAttempt(flipped, 0);
      expect(back.turnScore, review.turnScore);
    });

    test('indice fora da faixa e recusado', () {
      final review = reviewWith([WordOutcome.correct]);
      expect(() => engine.flipAttempt(review, 5), throwsRangeError);
    });

    test('os pontos so entram no placar no nextTurn', () {
      final review = reviewWith([WordOutcome.correct, WordOutcome.correct]);
      expect(review.playerById('p0').score, 0, reason: 'ainda em revisao');

      final next = engine.nextTurn(review, deck: headsUpDeck);
      expect(next.playerById('p0').score, 2);
    });
  });

  group('progressao da partida', () {
    /// Joga um turno inteiro: sorteia a fila, acerta [acertos] palavras e
    /// fecha o turno — pelo cronometro ou porque a fila esgotou.
    HeadsUpState playTurn(HeadsUpState from, int acertos) {
      HeadsUpState current =
          engine.beginTurn(from as HeadsUpReady, deck: headsUpDeck);

      for (var i = 0; i < acertos && current is HeadsUpPlaying; i++) {
        current = engine.answer(current, WordOutcome.correct);
      }

      final review = current is HeadsUpPlaying
          ? engine.endTurn(current)
          : current as HeadsUpTurnReview;

      return engine.nextTurn(review, deck: headsUpDeck);
    }

    test('a vez passa para o proximo jogador', () {
      final start = engine.start(config: headsUpConfig(), deck: headsUpDeck);
      final next = playTurn(start, 1);

      expect(next, isA<HeadsUpReady>());
      final ready = next as HeadsUpReady;
      expect(ready.turnIndex, 1);
      expect(ready.currentPlayer.id, 'p1');
      expect(ready.playerById('p0').score, 1);
      expect(ready.completedTurns, hasLength(1));
    });

    test('ninguem recebe uma palavra que ja saiu na partida', () {
      final start = engine.start(
        config: headsUpConfig(maxWordsPerTurn: 2),
        deck: headsUpDeck,
      );
      final segundoTurno = playTurn(start, 2) as HeadsUpReady;
      final playing = engine.beginTurn(segundoTurno, deck: headsUpDeck);

      expect(playing.turn.queue, isNot(contains('elefante')));
      expect(playing.turn.queue, isNot(contains('pinguim')));
      expect(playing.currentWord, 'tubarao');
    });

    test('baralho esgotado recomeca o ciclo em vez de travar', () {
      // 3 jogadores x 2 palavras = 6 = deck inteiro; o 2o giro recicla.
      var current = engine.start(
        config: headsUpConfig(maxWordsPerTurn: 2, turnsPerPlayer: 2),
        deck: headsUpDeck,
      ) as HeadsUpState;

      for (var i = 0; i < 3; i++) {
        current = playTurn(current, 2);
      }

      final quartoTurno = engine.beginTurn(
        current as HeadsUpReady,
        deck: headsUpDeck,
      );
      expect(quartoTurno.turn.queue, hasLength(2));
      expect(quartoTurno.currentWord, 'elefante', reason: 'ciclo reiniciado');
    });

    test('o ultimo turno leva ao placar final', () {
      var current = engine.start(
        config: headsUpConfig(playerCount: 2, maxWordsPerTurn: 2),
        deck: headsUpDeck,
      ) as HeadsUpState;

      current = playTurn(current, 2);
      expect(current, isA<HeadsUpReady>());
      expect((current as HeadsUpReady).isLastTurn, isTrue);

      current = playTurn(current, 1);
      expect(current, isA<HeadsUpGameOver>());

      final over = current as HeadsUpGameOver;
      expect(over.completedTurns, hasLength(2));
      expect(over.winners.single.id, 'p0');
      expect(over.allCorrectWords, hasLength(3));
    });
  });
}
