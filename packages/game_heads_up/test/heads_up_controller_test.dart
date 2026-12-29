import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_heads_up/game_heads_up.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

const deck = WordDeck(
  id: 'animais',
  gameId: 'heads_up',
  locale: 'pt_BR',
  category: 'Animais',
  difficulty: DeckDifficulty.easy,
  words: ['elefante', 'pinguim', 'tubarao', 'girafa'],
);

/// Preserva a ordem do baralho: a fila e sempre elefante, pinguim, ...
class _FirstRandomizer implements Randomizer {
  const _FirstRandomizer();

  @override
  int nextInt(int max) => 0;

  @override
  T pick<T>(List<T> items) => items.first;

  @override
  List<T> shuffled<T>(List<T> items) => List<T>.from(items);
}

const roster = [
  Player(id: 'p0', name: 'Ana'),
  Player(id: 'p1', name: 'Bia'),
];

ProviderContainer makeContainer() {
  final container = ProviderContainer(
    overrides: [
      deckRepositoryProvider
          .overrideWithValue(const InMemoryDeckRepository([deck])),
      randomizerProvider.overrideWithValue(const _FirstRandomizer()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

const config = HeadsUpConfig(
  players: roster,
  deckId: 'animais',
  maxWordsPerTurn: 2,
);

void main() {
  test('a partida comeca em null e vai para pronto', () {
    final container = makeContainer();
    expect(container.read(headsUpControllerProvider), isNull);

    container
        .read(headsUpControllerProvider.notifier)
        .start(config: config, deck: deck);

    final state = container.read(headsUpControllerProvider);
    expect(state, isA<HeadsUpReady>());
    expect((state! as HeadsUpReady).currentPlayer.name, 'Ana');
  });

  test('um turno completo aplica os pontos e passa a vez', () {
    final container = makeContainer();
    final controller = container.read(headsUpControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..beginTurn();

    expect(
      (container.read(headsUpControllerProvider)! as HeadsUpPlaying)
          .currentWord,
      'elefante',
    );

    controller
      ..answer(WordOutcome.correct)
      ..answer(WordOutcome.passed);

    // A fila tinha 2 cartas: o turno se encerra sozinho.
    final review =
        container.read(headsUpControllerProvider)! as HeadsUpTurnReview;
    expect(review.turnScore, 1);
    expect(review.finishedByExhaustion, isTrue);

    controller.nextTurn();
    final ready = container.read(headsUpControllerProvider)! as HeadsUpReady;
    expect(ready.currentPlayer.name, 'Bia');
    expect(ready.playerById('p0').score, 1);
  });

  test('corrigir na revisao muda o placar aplicado', () {
    final container = makeContainer();
    final controller = container.read(headsUpControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..beginTurn()
      ..answer(WordOutcome.passed)
      ..answer(WordOutcome.passed);

    expect(
      (container.read(headsUpControllerProvider)! as HeadsUpTurnReview)
          .turnScore,
      0,
    );

    controller
      ..flipAttempt(0)
      ..flipAttempt(1);

    expect(
      (container.read(headsUpControllerProvider)! as HeadsUpTurnReview)
          .turnScore,
      2,
    );

    controller.nextTurn();
    expect(
      container.read(headsUpControllerProvider)!.playerById('p0').score,
      2,
    );
  });

  test('o cronometro encerrando deixa a carta atual na fila', () {
    final container = makeContainer();
    container.read(headsUpControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..beginTurn()
      ..answer(WordOutcome.correct)
      ..endTurn();

    final review =
        container.read(headsUpControllerProvider)! as HeadsUpTurnReview;
    expect(review.turn.attempts, hasLength(1));
    expect(review.turn.currentWord, 'pinguim');
    expect(review.finishedByExhaustion, isFalse);
  });

  test('a partida termina depois do turno de todo mundo', () {
    final container = makeContainer();
    final controller = container.read(headsUpControllerProvider.notifier)
      ..start(config: config, deck: deck);

    for (var turno = 0; turno < 2; turno++) {
      controller
        ..beginTurn()
        ..answer(WordOutcome.correct)
        ..answer(WordOutcome.correct)
        ..nextTurn();
    }

    final over = container.read(headsUpControllerProvider);
    expect(over, isA<HeadsUpGameOver>());
    expect((over! as HeadsUpGameOver).allCorrectWords, hasLength(4));
  });

  test('transicoes fora de ordem sao ignoradas', () {
    final container = makeContainer();
    container.read(headsUpControllerProvider.notifier)
      ..beginTurn()
      ..answer(WordOutcome.correct)
      ..endTurn()
      ..nextTurn();
    expect(container.read(headsUpControllerProvider), isNull);
  });

  test('NoopTiltSource nao emite gesto algum', () async {
    // A logica de gesto de verdade (TiltGate) e testada no core, sem plugin.
    // Aqui so garantimos que a fonte inerte usada na web nao trava nada.
    const source = NoopTiltSource();
    expect(await source.gestures.toList(), isEmpty);
    source.reset();
    await source.dispose();
  });
}
