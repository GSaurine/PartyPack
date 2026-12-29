import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_bomb/game_bomb.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

const deck = WordDeck(
  id: 'bomb_animais',
  gameId: 'bomb',
  locale: 'pt_BR',
  category: 'Animais',
  difficulty: DeckDifficulty.easy,
  words: ['Animais que voam', 'Animais do mar', 'Animais da fazenda'],
);

/// Sempre o primeiro: comeca com Ana e o pavio sai no minimo da faixa (20s,
/// o padrao da tela de configuracao).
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

Widget wrap(Widget child) => ProviderScope(
      overrides: [
        deckRepositoryProvider
            .overrideWithValue(const InMemoryDeckRepository([deck])),
        randomizerProvider.overrideWithValue(const _FirstRandomizer()),
      ],
      child: MaterialApp(theme: PartyTheme.light(), home: child),
    );

void main() {
  testWidgets('com poucos jogadores, oferece cadastrar em vez de jogar',
      (tester) async {
    await tester.pumpWidget(
      wrap(const BombGamePage(roster: [Player(id: 'p0', name: 'Ana')])),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('precisa de ao menos'), findsOneWidget);
  });

  testWidgets('setup lista os temas e inicia a partida', (tester) async {
    await tester.pumpWidget(wrap(const BombGamePage(roster: roster)));
    await tester.pumpAndSettle();

    expect(find.text('Animais'), findsOneWidget);
    expect(find.text('Começar partida'), findsOneWidget);

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();

    expect(find.text('Animais que voam'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Acender o pavio'), findsOneWidget);
  });

  testWidgets('a bomba circula e estoura sem mostrar o tempo', (tester) async {
    await tester.pumpWidget(wrap(const BombGamePage(roster: roster)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();

    // A partir daqui o pulso anima para sempre: `pumpAndSettle` nunca
    // assentaria, entao os frames sao bombeados na mao.
    await tester.tap(find.text('Acender o pavio'));
    await tester.pump();

    expect(find.text('Com Ana'), findsOneWidget);
    expect(find.text('Passe para Bia'), findsOneWidget);
    // O jogo inteiro depende de ninguem saber quanto falta.
    expect(find.byType(CountdownRing), findsNothing);

    await tester.tap(find.text('Passar'));
    await tester.pump();
    expect(find.text('Com Bia'), findsOneWidget);

    // O pavio padrao com este randomizador e o minimo da faixa: 20s.
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();

    expect(find.text('Bia segurava!'), findsOneWidget);
    expect(find.text('Próxima rodada'), findsOneWidget);
  });
}
