import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_bomb/game_bomb.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

const deck = WordDeck(
  id: 'bomb_animais',
  gameId: 'bomb',
  locale: 'pt_BR',
  category: 'Animais',
  difficulty: DeckDifficulty.easy,
  words: ['Animais que voam', 'Animais do mar', 'Animais da fazenda'],
);

/// Sempre escolhe o primeiro: comeca com Ana, tema "Animais que voam",
/// pavio no minimo da faixa.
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
  Player(id: 'p2', name: 'Caio'),
];

const config = BombConfig(players: roster, deckId: 'bomb_animais');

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

void main() {
  test('a partida comeca em null e vai para ready', () {
    final container = makeContainer();
    expect(container.read(bombControllerProvider), isNull);

    container
        .read(bombControllerProvider.notifier)
        .start(config: config, deck: deck);

    final state = container.read(bombControllerProvider);
    expect(state, isA<BombReady>());

    final ready = state! as BombReady;
    expect(ready.firstHolder.name, 'Ana');
    expect(ready.round.category, 'Animais que voam');
  });

  test('uma rodada completa aplica os pontos e encerra a partida', () {
    final container = makeContainer();
    final controller = container.read(bombControllerProvider.notifier)
      ..start(
        config: config.copyWith(roundsToPlay: 1),
        deck: deck,
      )
      ..startRound();

    expect(container.read(bombControllerProvider), isA<BombPlaying>());

    // Ana passa para Bia; a bomba estoura na mao da Bia.
    controller
      ..pass()
      ..explode();

    final state = container.read(bombControllerProvider);
    expect(state, isA<BombExploded>());

    final exploded = state! as BombExploded;
    expect(exploded.holder.name, 'Bia');
    expect(exploded.playerById('p0').score, 1);
    expect(exploded.playerById('p1').score, 0);
    expect(exploded.playerById('p2').score, 1);
    expect(exploded.isLastRound, isTrue);

    controller.nextRound();
    expect(container.read(bombControllerProvider), isA<BombGameOver>());
  });

  test('a rodada seguinte comeca com quem esta depois de quem estourou', () {
    final container = makeContainer();
    final controller = container.read(bombControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..startRound()
      ..explode()
      ..nextRound();

    final state = container.read(bombControllerProvider)! as BombReady;
    expect(state.firstHolder.name, 'Bia');
    expect(state.round.category, 'Animais do mar');

    controller.reset();
    expect(container.read(bombControllerProvider), isNull);
  });

  test('jogar de novo zera o placar mantendo a mesa', () {
    final container = makeContainer();
    final controller = container.read(bombControllerProvider.notifier)
      ..start(config: config.copyWith(roundsToPlay: 1), deck: deck)
      ..startRound()
      ..explode()
      ..nextRound();

    final over = container.read(bombControllerProvider)! as BombGameOver;
    expect(over.winners.map((p) => p.name), ['Bia', 'Caio']);

    controller.playAgain();
    final again = container.read(bombControllerProvider)! as BombReady;
    expect(again.players.every((p) => p.score == 0), isTrue);
  });

  test('transicoes fora de ordem sao ignoradas em vez de quebrar a tela', () {
    final container = makeContainer();
    container.read(bombControllerProvider.notifier)
      ..pass()
      ..explode()
      ..nextRound()
      ..startRound();
    expect(container.read(bombControllerProvider), isNull);
  });
}
