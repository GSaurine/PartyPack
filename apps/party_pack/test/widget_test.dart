import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_pack/src/app.dart';
import 'package:party_pack/src/data/preferences.dart';
import 'package:party_pack/src/game_registry.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

const decks = [
  WordDeck(
    id: 'hu_animais',
    gameId: 'heads_up',
    locale: 'pt_BR',
    category: 'Animais',
    difficulty: DeckDifficulty.easy,
    words: ['elefante', 'pinguim', 'girafa'],
  ),
  WordDeck(
    id: 'bomb_animais',
    gameId: 'bomb',
    locale: 'pt_BR',
    category: 'Animais',
    difficulty: DeckDifficulty.easy,
    words: ['Animais que voam', 'Animais do mar'],
  ),
  WordDeck(
    id: 'stop_classico',
    gameId: 'stop',
    locale: 'pt_BR',
    category: 'Clássico',
    difficulty: DeckDifficulty.easy,
    words: ['Nome', 'Animal', 'Cor'],
  ),
  WordDeck(
    id: 'wl_classico',
    gameId: 'wavelength',
    locale: 'pt_BR',
    category: 'Clássico',
    difficulty: DeckDifficulty.easy,
    words: ['Frio;Quente', 'Feio;Bonito'],
  ),
];

Future<ProviderScope> buildApp({Map<String, Object> seed = const {}}) async {
  SharedPreferences.setMockInitialValues(seed);
  final preferences = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      deckRepositoryProvider
          .overrideWithValue(const InMemoryDeckRepository(decks)),
    ],
    child: const PartyPackApp(),
  );
}

void main() {
  testWidgets('o menu abre com a mesa vazia', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Party Pack'), findsOneWidget);
    expect(find.text('Nenhum jogador ainda'), findsOneWidget);
  });

  testWidgets('o menu monta a lista a partir do catalogo de jogos',
      (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    // A lista rola: os jogos do fim do catalogo so existem na arvore depois
    // de entrarem em cena.
    for (final game in gameCatalog) {
      await tester.scrollUntilVisible(find.text(game.title), 200);
      expect(
        find.text(game.title),
        findsOneWidget,
        reason: '${game.id} deveria aparecer no menu',
      );
    }
  });

  testWidgets('a mesa salva volta ao abrir o app', (tester) async {
    await tester.pumpWidget(
      await buildApp(
        seed: {
          'flutter.roster.players':
              '[{"id":"p1","name":"Ana"},{"id":"p2","name":"Bia"}]',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 na mesa'), findsOneWidget);
    expect(find.text('Ana, Bia'), findsOneWidget);
  });

  testWidgets('cadastrar um jogador atualiza o menu', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nenhum jogador ainda'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('1 na mesa'), findsOneWidget);
  });

  testWidgets('arrastar um jogador muda a ordem da mesa', (tester) async {
    await tester.pumpWidget(
      await buildApp(
        seed: {
          'flutter.roster.players':
              '[{"id":"p1","name":"Ana"},{"id":"p2","name":"Bia"},'
                  '{"id":"p3","name":"Caio"}]',
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 na mesa'));
    await tester.pumpAndSettle();

    List<String> order() {
      final names = ['Ana', 'Bia', 'Caio'];
      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      return names..sort((a, b) => top(a).compareTo(top(b)));
    }

    Future<void> drag(String name, double rows) async {
      final row = tester.getCenter(find.text('Bia')).dy -
          tester.getCenter(find.text('Ana')).dy;
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(name)),
      );
      await tester.pump(const Duration(seconds: 1));
      for (var step = 0; step < 10; step++) {
        await gesture.moveBy(Offset(0, row.abs() * rows / 10));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await drag('Ana', 1.2);
    expect(order(), ['Bia', 'Ana', 'Caio']);

    await drag('Caio', -2.2);
    expect(order(), ['Caio', 'Bia', 'Ana']);
  });

  testWidgets('o roster e compartilhado com o Quem sou eu', (tester) async {
    await tester.pumpWidget(
      await buildApp(
        seed: {
          'flutter.roster.players': '[{"id":"p1","name":"Ana"}]',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Quem sou eu'));
    await tester.pumpAndSettle();

    expect(find.text('Quem joga (1)'), findsOneWidget);
  });

  testWidgets('o roster e compartilhado com a Bomba-relogio', (tester) async {
    await tester.pumpWidget(
      await buildApp(
        seed: {
          'flutter.roster.players': '[{"id":"p1","name":"Ana"},'
              '{"id":"p2","name":"Bia"},{"id":"p3","name":"Caio"}]',
        },
      ),
    );
    await tester.pumpAndSettle();

    // O menu ja tem jogos suficientes para o card cair abaixo da dobra.
    await tester.scrollUntilVisible(find.text('Bomba-relógio'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bomba-relógio'));
    await tester.pumpAndSettle();

    expect(find.text('Começar partida'), findsOneWidget);
    expect(find.textContaining('Pavio: entre'), findsOneWidget);
  });

  testWidgets('o roster e compartilhado com o Stop', (tester) async {
    await tester.pumpWidget(
      await buildApp(
        seed: {
          'flutter.roster.players': '[{"id":"p1","name":"Ana"},'
              '{"id":"p2","name":"Bia"}]',
        },
      ),
    );
    await tester.pumpAndSettle();

    // O menu ja tem jogos suficientes para o card cair abaixo da dobra.
    await tester.scrollUntilVisible(find.text('Stop / Adedonha'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop / Adedonha'));
    await tester.pumpAndSettle();

    expect(find.text('Mesa (2 jogadores)'), findsOneWidget);
    expect(find.text('Categorias por rodada'), findsOneWidget);
  });

  testWidgets('o roster e compartilhado com o Wavelength', (tester) async {
    await tester.pumpWidget(
      await buildApp(
        seed: {
          'flutter.roster.players': '[{"id":"p1","name":"Ana"},'
              '{"id":"p2","name":"Bia"}]',
        },
      ),
    );
    await tester.pumpAndSettle();

    // O menu ja tem jogos suficientes para o card cair abaixo da dobra.
    await tester.scrollUntilVisible(find.text('Wavelength'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wavelength'));
    await tester.pumpAndSettle();

    expect(find.text('Mesa (2 jogadores)'), findsOneWidget);
    expect(find.text('Espectros'), findsOneWidget);
  });
}
