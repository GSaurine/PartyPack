import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_stop/game_stop.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

const deck = WordDeck(
  id: 'stop_classico',
  gameId: 'stop',
  locale: 'pt_BR',
  category: 'Clássico',
  difficulty: DeckDifficulty.easy,
  words: ['Nome', 'Animal', 'Cor', 'Fruta'],
);

/// Sempre o primeiro: letra 'A', categorias na ordem do baralho.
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

const config = StopConfig(
  players: roster,
  deckId: 'stop_classico',
  categoriesPerRound: 2,
  roundsToPlay: 1,
);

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

/// Julga todas as respostas pendentes com o mesmo veredito.
void judgeAll(
  StopController controller,
  ProviderContainer container,
  AnswerStatus status,
) {
  while (container.read(stopControllerProvider) is StopTallying) {
    final state = container.read(stopControllerProvider)! as StopTallying;
    controller.judge(playerId: state.currentPlayer.id, status: status);
  }
}

void main() {
  test('a partida comeca em null e vai para ready', () {
    final container = makeContainer();
    expect(container.read(stopControllerProvider), isNull);

    container
        .read(stopControllerProvider.notifier)
        .start(config: config, deck: deck);

    final state = container.read(stopControllerProvider);
    expect(state, isA<StopReady>());

    final ready = state! as StopReady;
    expect(ready.round.letter, 'A');
    expect(ready.round.categories, ['Nome', 'Animal']);
  });

  test('"Parou!" abre a conferencia no primeiro jogador', () {
    final container = makeContainer();
    container.read(stopControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..startRound()
      ..callStop();

    final state = container.read(stopControllerProvider)! as StopTallying;
    expect(state.currentCategory, 'Nome');
    expect(state.currentPlayer.name, 'Ana');
    expect(state.totalJudgments, 4);
  });

  test('o fim do tempo leva ao mesmo lugar que o "Parou!"', () {
    final container = makeContainer();
    container.read(stopControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..startRound()
      ..timeUp();

    expect(container.read(stopControllerProvider), isA<StopTallying>());
  });

  test('uma rodada completa aplica os pontos e encerra a partida', () {
    final container = makeContainer();
    final controller = container.read(stopControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..startRound()
      ..callStop();

    judgeAll(controller, container, AnswerStatus.valid);

    final result = container.read(stopControllerProvider)! as StopRoundResult;
    expect(result.pointsOf('p0'), 20);
    expect(result.playerById('p1').score, 20);
    expect(result.isLastRound, isTrue);

    controller.nextRound();
    expect(container.read(stopControllerProvider), isA<StopGameOver>());
  });

  test('jogar de novo zera o placar mantendo a mesa', () {
    final container = makeContainer();
    final controller = container.read(stopControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..startRound()
      ..callStop();

    judgeAll(controller, container, AnswerStatus.duplicate);
    controller
      ..nextRound()
      ..playAgain();

    final again = container.read(stopControllerProvider)! as StopReady;
    expect(again.players.every((p) => p.score == 0), isTrue);

    controller.reset();
    expect(container.read(stopControllerProvider), isNull);
  });

  test('transicoes fora de ordem sao ignoradas em vez de quebrar a tela', () {
    final container = makeContainer();
    container.read(stopControllerProvider.notifier)
      ..startRound()
      ..callStop()
      ..judge(playerId: 'p0', status: AnswerStatus.valid)
      ..nextRound();
    expect(container.read(stopControllerProvider), isNull);
  });
}
