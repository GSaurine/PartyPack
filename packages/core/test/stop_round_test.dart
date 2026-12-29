import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// No Stop, `words` guarda **nomes de categoria**, nao respostas.
const stopDeck = WordDeck(
  id: 'stop_classico',
  gameId: 'stop',
  locale: 'pt_BR',
  category: 'Clássico',
  difficulty: DeckDifficulty.easy,
  words: ['Nome', 'Animal', 'Cor', 'Fruta', 'Objeto', 'País'],
);

StopConfig stopConfig({
  int playerCount = 3,
  int categoriesPerRound = 2,
  int roundsToPlay = 4,
}) =>
    StopConfig(
      players: testPlayers(playerCount),
      deckId: stopDeck.id,
      categoriesPerRound: categoriesPerRound,
      roundsToPlay: roundsToPlay,
    );

/// Julga tudo com o mesmo veredito para chegar ao fim da rodada.
StopRoundResult tallyAll(
  StopEngine engine,
  StopReady ready, [
  AnswerStatus status = AnswerStatus.valid,
]) {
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

void main() {
  const engine = StopEngine(random: IdentityRandomizer());

  group('sorteio da rodada', () {
    test('a letra sai do alfabeto sem K, W e Y', () {
      expect(StopEngine.alphabet, hasLength(23));
      expect(StopEngine.alphabet, isNot(contains('K')));
      expect(StopEngine.alphabet, isNot(contains('W')));
      expect(StopEngine.alphabet, isNot(contains('Y')));

      for (var seed = 0; seed < 30; seed++) {
        final seeded = StopEngine(random: DefaultRandomizer(seed));
        final ready = seeded.start(config: stopConfig(), deck: stopDeck);
        expect(StopEngine.alphabet, contains(ready.round.letter));
      }
    });

    test('a rodada traz a quantidade de categorias pedida, sem repetir', () {
      final ready = engine.start(
        config: stopConfig(categoriesPerRound: 3),
        deck: stopDeck,
      );

      expect(ready.round.categories, hasLength(3));
      expect(ready.round.categories.toSet(), hasLength(3));
      expect(ready.round.index, 0);
    });

    test('pede mais categorias do que o baralho tem: usa o que existe', () {
      final ready = engine.start(
        config: stopConfig(categoriesPerRound: 20),
        deck: stopDeck,
      );

      expect(ready.round.categories, hasLength(stopDeck.words.length));
    });

    test('letras e categorias nao se repetem entre rodadas', () {
      final seeded = StopEngine(random: DefaultRandomizer(3));
      var ready = seeded.start(
        config: stopConfig(categoriesPerRound: 2, roundsToPlay: 3),
        deck: stopDeck,
      );

      final letters = <String>[ready.round.letter];
      final categories = <String>[...ready.round.categories];

      for (var i = 0; i < 2; i++) {
        final next = seeded.nextRound(tallyAll(seeded, ready), deck: stopDeck);
        ready = next as StopReady;
        letters.add(ready.round.letter);
        categories.addAll(ready.round.categories);
      }

      expect(letters.toSet(), hasLength(letters.length));
      expect(categories.toSet(), hasLength(categories.length));
      expect(categories.toSet(), stopDeck.words.toSet());
    });

    test('quando as categorias acabam, o baralho recomeca', () {
      // 6 categorias, 2 por rodada: a 4a rodada ja precisa reciclar.
      var ready = engine.start(
        config: stopConfig(categoriesPerRound: 2, roundsToPlay: 4),
        deck: stopDeck,
      );
      for (var i = 0; i < 3; i++) {
        ready = engine.nextRound(tallyAll(engine, ready), deck: stopDeck)
            as StopReady;
      }

      expect(ready.round.index, 3);
      expect(ready.round.categories, ['Nome', 'Animal']);
      expect(ready.usedCategories, {'Nome', 'Animal'});
    });
  });

  group('StopRound', () {
    test('so esta julgada quando todo mundo tem veredito em toda categoria',
        () {
      var round = const StopRound(
        index: 0,
        letter: 'A',
        categories: ['Nome', 'Animal'],
      );
      expect(round.isFullyJudged(2), isFalse);

      round = round
          .withJudgment(
            category: 'Nome',
            playerId: 'p0',
            status: AnswerStatus.valid,
          )
          .withJudgment(
            category: 'Nome',
            playerId: 'p1',
            status: AnswerStatus.invalid,
          );
      expect(round.isFullyJudged(2), isFalse, reason: 'falta a 2a categoria');

      round = round
          .withJudgment(
            category: 'Animal',
            playerId: 'p0',
            status: AnswerStatus.duplicate,
          )
          .withJudgment(
            category: 'Animal',
            playerId: 'p1',
            status: AnswerStatus.valid,
          );
      expect(round.isFullyJudged(2), isTrue);
    });

    test('statusFor devolve o veredito registrado', () {
      final round = const StopRound(
        index: 0,
        letter: 'A',
        categories: ['Nome'],
      ).withJudgment(
        category: 'Nome',
        playerId: 'p0',
        status: AnswerStatus.duplicate,
      );

      expect(round.statusFor('Nome', 'p0'), AnswerStatus.duplicate);
      expect(round.statusFor('Nome', 'p1'), isNull);
      expect(round.statusFor('Animal', 'p0'), isNull);
    });

    test('julgar de novo sobrescreve sem apagar os vizinhos', () {
      final round = const StopRound(
        index: 0,
        letter: 'A',
        categories: ['Nome'],
      )
          .withJudgment(
            category: 'Nome',
            playerId: 'p0',
            status: AnswerStatus.valid,
          )
          .withJudgment(
            category: 'Nome',
            playerId: 'p1',
            status: AnswerStatus.valid,
          )
          .withJudgment(
            category: 'Nome',
            playerId: 'p0',
            status: AnswerStatus.invalid,
          );

      expect(round.statusFor('Nome', 'p0'), AnswerStatus.invalid);
      expect(round.statusFor('Nome', 'p1'), AnswerStatus.valid);
    });
  });
}
