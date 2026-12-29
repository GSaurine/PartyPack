import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_heads_up/game_heads_up.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

const decks = [
  WordDeck(
    id: 'animais',
    gameId: 'heads_up',
    locale: 'pt_BR',
    category: 'Animais',
    difficulty: DeckDifficulty.easy,
    words: ['elefante', 'pinguim'],
  ),
  WordDeck(
    id: 'filmes',
    gameId: 'heads_up',
    locale: 'pt_BR',
    category: 'Filmes',
    difficulty: DeckDifficulty.medium,
    words: ['Matrix', 'Titanic'],
  ),
  WordDeck(
    id: 'bomb_lugares',
    gameId: 'bomb',
    locale: 'pt_BR',
    category: 'Lugares',
    difficulty: DeckDifficulty.easy,
    words: ['Lugares com praia', 'Lugares de montanha'],
  ),
];

Widget wrap(Widget child) => ProviderScope(
      overrides: [
        deckRepositoryProvider
            .overrideWithValue(const InMemoryDeckRepository(decks)),
      ],
      child: MaterialApp(theme: PartyTheme.light(), home: child),
    );

void main() {
  testWidgets('sem jogadores, manda cadastrar', (tester) async {
    await tester.pumpWidget(wrap(const HeadsUpGamePage(roster: [])));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cadastre pelo menos um'), findsOneWidget);
  });

  testWidgets('lista so as categorias do proprio jogo', (tester) async {
    await tester.pumpWidget(
      wrap(
        const HeadsUpGamePage(roster: [Player(id: 'p0', name: 'Ana')]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Animais'), findsOneWidget);
    expect(find.text('Filmes'), findsOneWidget);
    expect(
      find.text('Lugares'),
      findsNothing,
      reason: 'baralho de outro jogo nao aparece aqui',
    );
  });

  testWidgets('comecar leva a tela de preparo do primeiro jogador',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        const HeadsUpGamePage(roster: [Player(id: 'p0', name: 'Ana')]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(find.text('É a vez de'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Estou pronto'), findsOneWidget);
  });
}
