import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_wavelength/game_wavelength.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';

const deck = WordDeck(
  id: 'wl_classico',
  gameId: 'wavelength',
  locale: 'pt_BR',
  category: 'Clássico',
  difficulty: DeckDifficulty.easy,
  words: ['Frio;Quente', 'Feio;Bonito', 'Barato;Caro'],
);

/// Sempre o primeiro: par "Frio;Quente" e alvo no minimo da escala (5).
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

const config = WavelengthConfig(
  players: roster,
  deckId: 'wl_classico',
  roundsToPlay: 2,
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

void main() {
  test('a partida comeca em null e vai para dealing', () {
    final container = makeContainer();
    expect(container.read(wavelengthControllerProvider), isNull);

    container
        .read(wavelengthControllerProvider.notifier)
        .start(config: config, deck: deck);

    final state = container.read(wavelengthControllerProvider);
    expect(state, isA<WavelengthDealing>());

    final dealing = state! as WavelengthDealing;
    expect(dealing.clueGiver.name, 'Ana');
    expect(dealing.pair.left, 'Frio');
  });

  test('uma rodada completa pontua a mesa inteira', () {
    final container = makeContainer();
    final controller = container.read(wavelengthControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..reveal()
      ..conceal();

    expect(
      container.read(wavelengthControllerProvider),
      isA<WavelengthGuessing>(),
    );

    // Alvo em 5 com este randomizador; palpite em 10 => distancia 5 => 3.
    controller.submitGuess(10);

    final result =
        container.read(wavelengthControllerProvider)! as WavelengthRoundResult;
    expect(result.distance, 5);
    expect(result.sharedPoints, 3);
    for (final player in result.players) {
      expect(player.score, 3);
    }
  });

  test('acertar em cheio da o bonus so para quem deu a dica', () {
    final container = makeContainer();
    final controller = container.read(wavelengthControllerProvider.notifier)
      ..start(config: config, deck: deck)
      ..reveal()
      ..conceal()
      ..submitGuess(WavelengthEngine.minTarget);

    final result =
        container.read(wavelengthControllerProvider)! as WavelengthRoundResult;
    expect(result.isBullseye, isTrue);
    expect(result.playerById('p0').score, 5);
    expect(result.playerById('p1').score, 4);

    // A dica gira para o proximo jogador.
    controller.nextRound();
    final dealing =
        container.read(wavelengthControllerProvider)! as WavelengthDealing;
    expect(dealing.clueGiver.name, 'Bia');
    expect(dealing.pair.left, 'Feio');
  });

  test('a ultima rodada leva ao placar final, e jogar de novo zera', () {
    final container = makeContainer();
    final controller = container.read(wavelengthControllerProvider.notifier)
      ..start(config: config.copyWith(roundsToPlay: 1), deck: deck)
      ..reveal()
      ..conceal()
      ..submitGuess(50)
      ..nextRound();

    final over =
        container.read(wavelengthControllerProvider)! as WavelengthGameOver;
    expect(over.roundsPlayed, 1);
    expect(over.teamScore, 0, reason: 'palpite longe do alvo');

    controller.playAgain();
    expect(
      container.read(wavelengthControllerProvider),
      isA<WavelengthDealing>(),
    );

    controller.reset();
    expect(container.read(wavelengthControllerProvider), isNull);
  });

  test('transicoes fora de ordem sao ignoradas em vez de quebrar a tela', () {
    final container = makeContainer();
    container.read(wavelengthControllerProvider.notifier)
      ..conceal()
      ..submitGuess(50)
      ..nextRound()
      ..reveal();
    expect(container.read(wavelengthControllerProvider), isNull);
  });
}
