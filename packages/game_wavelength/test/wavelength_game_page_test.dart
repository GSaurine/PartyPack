import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_wavelength/game_wavelength.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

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
  testWidgets('sozinho, oferece cadastrar em vez de jogar', (tester) async {
    await tester.pumpWidget(
      wrap(const WavelengthGamePage(roster: [Player(id: 'p0', name: 'Ana')])),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('precisa de ao menos'), findsOneWidget);
  });

  testWidgets('setup lista os baralhos e inicia a partida', (tester) async {
    await tester.pumpWidget(wrap(const WavelengthGamePage(roster: roster)));
    await tester.pumpAndSettle();

    expect(find.text('Clássico'), findsOneWidget);

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();

    expect(find.text('Passe o celular para'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('o alvo so aparece com o dedo na tela', (tester) async {
    await tester.pumpWidget(wrap(const WavelengthGamePage(roster: roster)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Sou '));
    await tester.pumpAndSettle();

    expect(find.text('Segure para ver o alvo'), findsOneWidget);

    final gesture = await tester.press(find.text('Segure para ver o alvo'));
    await tester.pumpAndSettle();
    expect(find.text('O alvo está aqui'), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Segure para ver o alvo'), findsOneWidget);
  });

  testWidgets('a mesa arrasta o palpite e o resultado revela o alvo',
      (tester) async {
    await tester.pumpWidget(wrap(const WavelengthGamePage(roster: roster)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Sou '));
    await tester.pumpAndSettle();

    final gesture = await tester.press(find.text('Segure para ver o alvo'));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Já dei a dica'));
    await tester.pumpAndSettle();

    expect(find.text('Onde está o alvo?'), findsOneWidget);
    expect(find.byType(SpectrumDial), findsOneWidget);

    // Toca perto da ponta esquerda da barra: o palpite vai para perto do 0.
    final dial = tester.getRect(find.byType(SpectrumDial));
    await tester.tapAt(Offset(dial.left + 4, dial.center.dy));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirmar palpite'));
    await tester.pumpAndSettle();

    // Alvo em 5 com este randomizador: o palpite quase encosta nele.
    expect(find.textContaining('para a mesa'), findsOneWidget);
    expect(find.text('Próxima rodada'), findsOneWidget);
  });
}
