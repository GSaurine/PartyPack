import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const bombDeck = WordDeck(
  id: 'bomb_animais',
  gameId: 'bomb',
  locale: 'pt_BR',
  category: 'Animais',
  difficulty: DeckDifficulty.easy,
  words: [
    'Animais que voam',
    'Animais do mar',
    'Animais da fazenda',
    'Animais com listras',
  ],
);

BombConfig bombConfig({
  int playerCount = 4,
  Duration fuseMin = const Duration(seconds: 20),
  Duration fuseMax = const Duration(seconds: 70),
  int roundsToPlay = 3,
}) =>
    BombConfig(
      players: testPlayers(playerCount),
      deckId: bombDeck.id,
      fuseMin: fuseMin,
      fuseMax: fuseMax,
      roundsToPlay: roundsToPlay,
    );

/// Leva a rodada corrente ate a explosao apos [passes] passadas.
BombExploded burn(BombEngine engine, BombReady ready, {int passes = 0}) {
  var playing = engine.startRound(ready);
  for (var i = 0; i < passes; i++) {
    playing = engine.pass(playing);
  }
  return engine.explode(playing);
}

void main() {
  // IdentityRandomizer: primeiro segurador = p0, categoria = a primeira
  // ainda nao usada, pavio = fuseMin.
  const engine = BombEngine(random: IdentityRandomizer());

  group('start', () {
    test('rejeita configuracao invalida', () {
      expect(
        () => engine.start(
          config: bombConfig(playerCount: 2),
          deck: bombDeck,
        ),
        throwsA(isA<BombConfigException>()),
      );
    });

    test('zera o placar e sorteia categoria e primeiro segurador', () {
      final ready = engine.start(config: bombConfig(), deck: bombDeck);

      expect(ready.round.index, 0);
      expect(ready.round.category, 'Animais que voam');
      expect(ready.firstHolder.id, 'p0');
      expect(ready.players.every((p) => p.score == 0), isTrue);
      expect(ready.round.fuseDuration, isNull, reason: 'pavio so no start');
    });

    test('a fila e uma rotacao da mesa a partir de quem segura', () {
      final ready = engine.start(config: bombConfig(), deck: bombDeck);
      expect(ready.round.holderOrder, ['p0', 'p1', 'p2', 'p3']);
    });
  });

  group('pass', () {
    test('o celular da a volta na mesa', () {
      final playing = engine.startRound(
        engine.start(config: bombConfig(), deck: bombDeck),
      );

      expect(playing.currentHolder.id, 'p0');
      expect(playing.nextHolder.id, 'p1');

      var current = playing;
      for (final expected in ['p1', 'p2', 'p3', 'p0', 'p1']) {
        current = engine.pass(current);
        expect(current.currentHolder.id, expected);
      }
    });

    test('passar nao mexe no pavio nem no placar', () {
      final playing = engine.startRound(
        engine.start(config: bombConfig(), deck: bombDeck),
      );
      final passed = engine.pass(playing);

      expect(passed.fuseDuration, playing.fuseDuration);
      expect(passed.players, playing.players);
    });
  });

  group('pavio', () {
    test('a duracao sorteada cai sempre dentro da faixa', () {
      const min = Duration(seconds: 15);
      const max = Duration(seconds: 45);

      for (var seed = 0; seed < 50; seed++) {
        final seeded = BombEngine(random: DefaultRandomizer(seed));
        final playing = seeded.startRound(
          seeded.start(
            config: bombConfig(fuseMin: min, fuseMax: max),
            deck: bombDeck,
          ),
        );

        expect(playing.fuseDuration, greaterThanOrEqualTo(min));
        expect(playing.fuseDuration, lessThanOrEqualTo(max));
      }
    });

    test('faixa larga produz duracoes diferentes entre rodadas', () {
      final seeded = BombEngine(random: DefaultRandomizer(7));
      final fuses = <Duration>{};

      var state = seeded.start(
        config: bombConfig(roundsToPlay: 10),
        deck: bombDeck,
      );
      for (var i = 0; i < 10; i++) {
        final playing = seeded.startRound(state);
        fuses.add(playing.fuseDuration);
        final next = seeded.nextRound(seeded.explode(playing), deck: bombDeck);
        if (next is! BombReady) break;
        state = next;
      }

      expect(fuses.length, greaterThan(1));
    });
  });

  group('explode', () {
    test('da +1 a todos menos quem segurava', () {
      final exploded = burn(
        engine,
        engine.start(config: bombConfig(), deck: bombDeck),
        passes: 2,
      );

      expect(exploded.holderId, 'p2');
      expect(exploded.points, {'p0': 1, 'p1': 1, 'p3': 1});
      expect(exploded.playerById('p2').score, 0);
      for (final id in ['p0', 'p1', 'p3']) {
        expect(exploded.playerById(id).score, 1);
      }
    });

    test('survivors lista todo mundo menos quem estourou', () {
      final exploded = burn(
        engine,
        engine.start(config: bombConfig(), deck: bombDeck),
      );
      expect(
        exploded.survivors.map((p) => p.id),
        ['p1', 'p2', 'p3'],
      );
    });
  });

  group('nextRound', () {
    test('comeca com o jogador seguinte ao que estourou', () {
      final exploded = burn(
        engine,
        engine.start(config: bombConfig(), deck: bombDeck),
        passes: 1,
      );
      expect(exploded.holderId, 'p1');

      final next = engine.nextRound(exploded, deck: bombDeck);
      expect(next, isA<BombReady>());
      expect((next as BombReady).firstHolder.id, 'p2');
      expect(next.round.index, 1);
    });

    test('nao repete categoria enquanto o baralho tiver tema novo', () {
      var state = engine.start(
        config: bombConfig(roundsToPlay: 4),
        deck: bombDeck,
      );
      final seen = <String>[state.round.category];

      for (var i = 0; i < 3; i++) {
        final next = engine.nextRound(burn(engine, state), deck: bombDeck);
        state = next as BombReady;
        seen.add(state.round.category);
      }

      expect(seen.toSet().length, seen.length);
      expect(seen, bombDeck.words);
    });

    test('recicla o baralho quando as categorias acabam', () {
      var state = engine.start(
        config: bombConfig(roundsToPlay: 6),
        deck: bombDeck,
      );
      for (var i = 0; i < 4; i++) {
        state =
            engine.nextRound(burn(engine, state), deck: bombDeck) as BombReady;
      }

      expect(state.round.index, 4);
      expect(state.round.category, bombDeck.words.first);
      expect(state.usedCategories, {bombDeck.words.first});
    });

    test('encerra a partida na ultima rodada, mantendo o placar', () {
      var state = engine.start(
        config: bombConfig(roundsToPlay: 2),
        deck: bombDeck,
      );
      state =
          engine.nextRound(burn(engine, state), deck: bombDeck) as BombReady;

      final over = engine.nextRound(burn(engine, state), deck: bombDeck);
      expect(over, isA<BombGameOver>());

      final game = over as BombGameOver;
      expect(game.roundsPlayed, 2);
      // p0 estourou na rodada 1; p1 na rodada 2 (segurador seguinte).
      expect(game.playerById('p0').score, 1);
      expect(game.playerById('p1').score, 1);
      expect(game.playerById('p2').score, 2);
      expect(game.winners.map((p) => p.id), ['p2', 'p3']);
    });
  });
}
