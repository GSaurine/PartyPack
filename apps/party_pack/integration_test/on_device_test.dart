import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_pack/src/app.dart';
import 'package:party_pack/src/data/asset_deck_repository.dart';
import 'package:party_pack/src/data/preferences.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:party_pack_ui/party_pack_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Teste de ponta a ponta rodando no aparelho de verdade.
///
/// O que ele cobre e o que nenhum teste de widget cobre:
///
/// * os JSONs dos assets sao lidos pelo `rootBundle` real — um `index.json`
///   desatualizado ou um par de espectro mal formado quebra aqui;
/// * o layout e medido de verdade, e qualquer `RenderFlex overflowed` vira
///   falha de teste;
/// * os gestos (segurar para revelar, arrastar o espectro) passam pelo
///   pipeline de ponteiros real.
///
/// Cada fluxo roda em retrato **e** em paisagem: o celular fica no meio da
/// mesa e vira de lado o tempo todo, entao "so testar em pe" esconde metade
/// dos problemas de layout.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const rosterJson = '[{"id":"p1","name":"Ana"},'
      '{"id":"p2","name":"Bia"},{"id":"p3","name":"Caio"}]';

  /// Fixa a superficie logica para o teste nao depender de como o aparelho
  /// esta deitado na hora.
  void useSurface(WidgetTester tester, Size logical) {
    final dpr = tester.view.devicePixelRatio;
    tester.view.physicalSize = logical * dpr;
    addTearDown(tester.view.resetPhysicalSize);
  }

  Future<void> bootApp(WidgetTester tester, Size surface) async {
    useSurface(tester, surface);
    SharedPreferences.setMockInitialValues({
      'flutter.roster.players': rosterJson,
    });
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          // O repositorio de verdade: le os assets pelo rootBundle.
          deckRepositoryProvider.overrideWithValue(AssetDeckRepository()),
        ],
        child: const PartyPackApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Abre um jogo pelo menu, rolando ate o card aparecer.
  Future<void> openGame(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(find.text(title), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  group('conteudo dos assets', () {
    testWidgets('todos os baralhos de todos os jogos carregam do bundle',
        (tester) async {
      final repository = AssetDeckRepository();

      for (final gameId in const [
        'heads_up',
        'bomb',
        'stop',
        'wavelength',
      ]) {
        final decks = await repository.decksFor(
          locale: 'pt_BR',
          gameId: gameId,
        );

        expect(decks, isNotEmpty, reason: 'nenhum baralho para $gameId');
        for (final deck in decks) {
          expect(deck.gameId, gameId, reason: '${deck.id} no jogo errado');
          expect(
            deck.words.length,
            greaterThanOrEqualTo(2),
            reason: '${deck.id} tem palavras de menos',
          );
        }
      }
    });

    testWidgets('todo espectro do Wavelength tem os dois lados',
        (tester) async {
      final decks = await AssetDeckRepository().decksFor(
        locale: 'pt_BR',
        gameId: 'wavelength',
      );

      for (final deck in decks) {
        for (final raw in deck.words) {
          // Lanca FormatException se o par estiver quebrado no JSON.
          final pair = SpectrumPair.parse(raw);
          expect(pair.left, isNotEmpty);
          expect(pair.right, isNotEmpty);
        }
      }
    });
  });

  const surfaces = <String, Size>{
    'retrato': Size(384, 832),
    'paisagem': Size(832, 384),
  };

  for (final surface in surfaces.entries) {
    group('em ${surface.key}', () {
      final size = surface.value;

      testWidgets('o menu lista a mesa salva e todos os jogos', (tester) async {
        await bootApp(tester, size);

        expect(find.text('3 na mesa'), findsOneWidget);
        for (final game in const [
          'Quem sou eu',
          'Bomba-relógio',
          'Stop / Adedonha',
          'Wavelength',
        ]) {
          await tester.scrollUntilVisible(find.text(game), 200);
          expect(find.text(game), findsOneWidget);
        }
      });

      testWidgets('Bomba: setup -> pavio aceso -> passa o celular',
          (tester) async {
        await bootApp(tester, size);
        await openGame(tester, 'Bomba-relógio');

        expect(find.text('Mesa (3 jogadores)'), findsOneWidget);
        // A contagem de temas fica abaixo dos chips: rola ate ela.
        await tester.scrollUntilVisible(
          find.textContaining('temas de rodada'),
          200,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Começar partida'));
        await tester.pumpAndSettle();

        // O tema e o primeiro segurador vem de sorteio real, entao o teste
        // le quem comecou em vez de supor um nome.
        expect(find.text('O tema é'), findsOneWidget);
        expect(find.text('Começa com'), findsOneWidget);

        const mesa = ['Ana', 'Bia', 'Caio'];
        final comeca = mesa.indexWhere(
          (nome) => find.text(nome).evaluate().isNotEmpty,
        );
        expect(comeca, isNot(-1), reason: 'ninguem foi sorteado para comecar');

        await tester.tap(find.text('Acender o pavio'));
        await tester.pump();

        // A partir daqui o pulso anima para sempre: nada de pumpAndSettle.
        expect(find.text('Com ${mesa[comeca]}'), findsOneWidget);
        expect(
          find.byType(CountdownRing),
          findsNothing,
          reason: 'o tempo restante nunca pode aparecer',
        );

        // O celular anda para o lado, sempre na mesma ordem da mesa.
        for (var passada = 1; passada <= 3; passada++) {
          final proximo = mesa[(comeca + passada) % mesa.length];
          expect(find.text('Passe para $proximo'), findsOneWidget);

          await tester.tap(find.text('Passar'));
          await tester.pump();
          expect(find.text('Com $proximo'), findsOneWidget);
        }
      });

      testWidgets('Stop: letra -> Parou! -> conferencia inteira -> tabela',
          (tester) async {
        await bootApp(tester, size);
        await openGame(tester, 'Stop / Adedonha');

        await tester.tap(find.text('Começar partida'));
        await tester.pumpAndSettle();

        expect(find.text('A letra é'), findsOneWidget);
        await tester.tap(find.text('Começar a rodada'));
        await tester.pumpAndSettle();

        expect(find.byType(CountdownRing), findsOneWidget);
        await tester.tap(find.text('Parou!'));
        await tester.pumpAndSettle();

        // 5 categorias x 3 jogadores, alternando os vereditos para exercitar
        // as tres colunas da tabela de pontos.
        var judged = 0;
        while (find.textContaining('escreveu?').evaluate().isNotEmpty) {
          final label = switch (judged % 3) {
            0 => 'Vale e ninguém repetiu',
            1 => 'Vale, mas repetiu',
            _ => 'Não vale',
          };
          await tester.tap(find.textContaining(label));
          await tester.pumpAndSettle();
          judged++;
          expect(
            judged,
            lessThanOrEqualTo(60),
            reason: 'a conferencia nao fecha',
          );
        }

        expect(judged, 15, reason: '5 categorias x 3 jogadores');
        expect(find.text('Total'), findsOneWidget);
        expect(find.text('Próxima rodada'), findsOneWidget);
      });

      testWidgets('Wavelength: alvo escondido -> palpite -> resultado',
          (tester) async {
        await bootApp(tester, size);
        await openGame(tester, 'Wavelength');

        await tester.tap(find.text('Começar partida'));
        await tester.pumpAndSettle();

        expect(find.text('Passe o celular para'), findsOneWidget);
        await tester.tap(find.textContaining('Sou '));
        await tester.pumpAndSettle();

        // Segura: o alvo aparece. Solta: some.
        final gesture = await tester.press(find.text('Segure para ver o alvo'));
        await tester.pumpAndSettle();
        expect(find.text('O alvo está aqui'), findsOneWidget);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.text('Segure para ver o alvo'), findsOneWidget);

        await tester.tap(find.text('Já dei a dica'));
        await tester.pumpAndSettle();

        expect(find.text('Onde está o alvo?'), findsOneWidget);

        // Arrasta o palpite e confirma.
        final dial = tester.getRect(find.byType(SpectrumDial));
        await tester.dragFrom(dial.center, Offset(dial.width / 3, 0));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirmar palpite'));
        await tester.pumpAndSettle();

        expect(find.text('Próxima rodada'), findsOneWidget);
        // Em tela baixa a linha de pontos fica abaixo da dobra da lista.
        await tester.scrollUntilVisible(
          find.textContaining('para a mesa'),
          200,
        );
        expect(find.textContaining('para a mesa'), findsOneWidget);
      });

      testWidgets('Quem sou eu continua abrindo', (tester) async {
        await bootApp(tester, size);

        await openGame(tester, 'Quem sou eu');
        expect(find.textContaining('Quem joga'), findsOneWidget);
      });
    });
  }
}
