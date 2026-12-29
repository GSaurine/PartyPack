import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// No Wavelength, `words` guarda pares "esquerda;direita".
const wavelengthDeck = WordDeck(
  id: 'wl_classico',
  gameId: 'wavelength',
  locale: 'pt_BR',
  category: 'Clássico',
  difficulty: DeckDifficulty.easy,
  words: ['Frio;Quente', 'Feio;Bonito', 'Barato;Caro', 'Chato;Divertido'],
);

WavelengthConfig wavelengthConfig({
  int playerCount = 3,
  int roundsToPlay = 3,
}) =>
    WavelengthConfig(
      players: testPlayers(playerCount),
      deckId: wavelengthDeck.id,
      roundsToPlay: roundsToPlay,
    );

/// Percorre dealing -> revealing -> guessing -> resultado com um palpite.
WavelengthRoundResult play(
  WavelengthEngine engine,
  WavelengthDealing dealing,
  int guess,
) =>
    engine.submitGuess(engine.conceal(engine.reveal(dealing)), guess);

void main() {
  // IdentityRandomizer: par = o primeiro nao usado, alvo = minTarget (5),
  // porque `nextInt` devolve 0.
  const engine = WavelengthEngine(random: IdentityRandomizer());

  group('start', () {
    test('rejeita configuracao invalida', () {
      expect(
        () => engine.start(
          config: wavelengthConfig(playerCount: 1),
          deck: wavelengthDeck,
        ),
        throwsA(isA<WavelengthConfigException>()),
      );
    });

    test('zera o placar e monta a primeira rodada', () {
      final dealing = engine.start(
        config: wavelengthConfig(),
        deck: wavelengthDeck,
      );

      expect(dealing.pair, const SpectrumPair(left: 'Frio', right: 'Quente'));
      expect(dealing.clueGiver.id, 'p0');
      expect(dealing.round.guess, isNull);
      expect(dealing.players.every((p) => p.score == 0), isTrue);
    });

    test('o alvo fica sempre dentro de [5, 95]', () {
      for (var seed = 0; seed < 50; seed++) {
        final seeded = WavelengthEngine(random: DefaultRandomizer(seed));
        final dealing = seeded.start(
          config: wavelengthConfig(),
          deck: wavelengthDeck,
        );

        expect(
          dealing.round.target,
          greaterThanOrEqualTo(WavelengthEngine.minTarget),
        );
        expect(
          dealing.round.target,
          lessThanOrEqualTo(WavelengthEngine.maxTarget),
        );
      }
    });
  });

  group('reveal e conceal', () {
    test('o alvo aparece na revelacao e some no palpite', () {
      final dealing = engine.start(
        config: wavelengthConfig(),
        deck: wavelengthDeck,
      );

      final revealing = engine.reveal(dealing);
      expect(revealing.target, dealing.round.target);

      final guessing = engine.conceal(revealing);
      expect(guessing.round.target, dealing.round.target);
      expect(guessing.round.guess, isNull, reason: 'ninguem chutou ainda');
    });
  });

  group('submitGuess', () {
    test('pontua a mesa inteira pela distancia', () {
      final dealing = engine.start(
        config: wavelengthConfig(),
        deck: wavelengthDeck,
      );
      // Alvo em 5 (IdentityRandomizer); palpite em 15 => distancia 10 => 2.
      final result = play(engine, dealing, 15);

      expect(result.target, 5);
      expect(result.guess, 15);
      expect(result.distance, 10);
      expect(result.sharedPoints, 2);
      for (final player in result.players) {
        expect(player.score, 2, reason: 'e cooperativo');
      }
    });

    test('alvo exato da o bonus so para quem deu a dica', () {
      final dealing = engine.start(
        config: wavelengthConfig(),
        deck: wavelengthDeck,
      );
      final result = play(engine, dealing, dealing.round.target);

      expect(result.isBullseye, isTrue);
      expect(result.playerById('p0').score, 5, reason: '4 + 1 de bonus');
      expect(result.playerById('p1').score, 4);
      expect(result.playerById('p2').score, 4);
    });

    test('recusa palpite fora da escala', () {
      final guessing = engine.conceal(
        engine.reveal(
          engine.start(config: wavelengthConfig(), deck: wavelengthDeck),
        ),
      );

      expect(() => engine.submitGuess(guessing, -1), throwsArgumentError);
      expect(() => engine.submitGuess(guessing, 101), throwsArgumentError);
    });
  });

  group('nextRound', () {
    test('a dica gira pela mesa e o espectro nao repete', () {
      var dealing = engine.start(
        config: wavelengthConfig(roundsToPlay: 3),
        deck: wavelengthDeck,
      );

      final clueGivers = <String>[dealing.clueGiver.id];
      final pairs = <String>[dealing.pair.raw];

      for (var i = 0; i < 2; i++) {
        final next = engine.nextRound(
          play(engine, dealing, 50),
          deck: wavelengthDeck,
        );
        dealing = next as WavelengthDealing;
        clueGivers.add(dealing.clueGiver.id);
        pairs.add(dealing.pair.raw);
      }

      expect(clueGivers, ['p0', 'p1', 'p2']);
      expect(pairs, ['Frio;Quente', 'Feio;Bonito', 'Barato;Caro']);
    });

    test('quando os pares acabam, o baralho recomeca', () {
      var dealing = engine.start(
        config: wavelengthConfig(roundsToPlay: 6),
        deck: wavelengthDeck,
      );
      for (var i = 0; i < 4; i++) {
        dealing = engine.nextRound(
          play(engine, dealing, 50),
          deck: wavelengthDeck,
        ) as WavelengthDealing;
      }

      expect(dealing.round.index, 4);
      expect(dealing.pair.raw, wavelengthDeck.words.first);
      expect(dealing.usedPairs, {wavelengthDeck.words.first});
    });

    test('encerra a partida na ultima rodada, somando o placar da mesa', () {
      var dealing = engine.start(
        config: wavelengthConfig(roundsToPlay: 2),
        deck: wavelengthDeck,
      );
      // Duas rodadas com distancia 10 => 2 pontos por rodada por jogador.
      var result = play(engine, dealing, 15);
      dealing =
          engine.nextRound(result, deck: wavelengthDeck) as WavelengthDealing;
      result = play(engine, dealing, 15);

      final over = engine.nextRound(result, deck: wavelengthDeck);
      expect(over, isA<WavelengthGameOver>());

      final game = over as WavelengthGameOver;
      expect(game.roundsPlayed, 2);
      expect(game.players.every((p) => p.score == 4), isTrue);
      expect(game.teamScore, 12);
      expect(game.winners, hasLength(3));
    });
  });
}
