import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_stop/game_stop.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

const deck = WordDeck(
  id: 'stop_classico',
  gameId: 'stop',
  locale: 'pt_BR',
  category: 'Clássico',
  difficulty: DeckDifficulty.easy,
  words: ['Nome', 'Animal', 'Cor', 'Fruta'],
);

/// Sempre o primeiro: letra 'A' e categorias na ordem do baralho.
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
      wrap(const StopGamePage(roster: [Player(id: 'p0', name: 'Ana')])),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('precisa de ao menos'), findsOneWidget);
  });

  testWidgets('setup lista as listas de categorias e inicia a partida',
      (tester) async {
    await tester.pumpWidget(wrap(const StopGamePage(roster: roster)));
    await tester.pumpAndSettle();

    expect(find.text('Clássico'), findsOneWidget);

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();

    expect(find.text('A letra é'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Começar a rodada'), findsOneWidget);
  });

  testWidgets('o cronometro aparece e o "Parou!" abre a conferencia',
      (tester) async {
    await tester.pumpWidget(wrap(const StopGamePage(roster: roster)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar a rodada'));
    await tester.pumpAndSettle();

    // Diferente da Bomba, aqui o tempo restante e para ser visto.
    expect(find.byType(CountdownRing), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);

    await tester.tap(find.text('Parou!'));
    await tester.pumpAndSettle();

    expect(find.text('Conferência'), findsOneWidget);
    expect(find.text('Nome'), findsOneWidget);
    expect(find.text('O que Ana escreveu?'), findsOneWidget);
  });

  testWidgets('a conferencia soma os pontos e fecha a rodada', (tester) async {
    await tester.pumpWidget(wrap(const StopGamePage(roster: roster)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar a rodada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parou!'));
    await tester.pumpAndSettle();

    // 5 categorias x 2 jogadores: tudo valido e unico.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.textContaining('Vale e ninguém repetiu'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Rodada 1'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    // 4 categorias x 10 pontos. O segundo jogador fica abaixo da dobra da
    // lista, entao basta encontrar a linha visivel.
    expect(find.textContaining('+40 nesta rodada'), findsAtLeastNWidgets(1));
  });
}
