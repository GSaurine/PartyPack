/// Dependencias que todo jogo do Party Pack precisa, declaradas em um lugar so.
///
/// Existe porque dois jogos diferentes nao podem cada um declarar seu proprio
/// `deckRepositoryProvider`: o `main` sobrescreveria um e o outro continuaria
/// lancando. Este pacote e a fronteira entre "o app sabe ler assets" e "os
/// jogos so sabem pedir baralhos".
///
/// Sem widgets de proposito — e wiring, nao interface.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';

/// De onde vem os baralhos.
///
/// Sem implementacao padrao: o app sobrescreve no `ProviderScope` com a
/// implementacao que le `rootBundle`; os testes sobrescrevem com um
/// [InMemoryDeckRepository]. Falhar alto aqui e melhor do que um repositorio
/// vazio silencioso.
final Provider<DeckRepository> deckRepositoryProvider =
    Provider<DeckRepository>(
  (ref) => throw UnimplementedError(
    'Sobrescreva deckRepositoryProvider no ProviderScope do app.',
  ),
);

/// Idioma do conteudo. Ponto unico de troca quando a i18n entrar.
final Provider<String> contentLocaleProvider =
    Provider<String>((ref) => 'pt_BR');

/// Fonte de aleatoriedade dos jogos.
///
/// Sobrescrever com `DefaultRandomizer(42)` deixa uma partida inteira
/// reproduzivel — util em teste de widget e ao investigar um bug relatado.
final Provider<Randomizer> randomizerProvider =
    Provider<Randomizer>((ref) => DefaultRandomizer());

/// Baralhos disponiveis para um jogo, no idioma ativo.
///
/// `family` pelo id do jogo: cada jogo observa so o proprio conteudo.
final FutureProviderFamily<List<WordDeck>, String> decksForGameProvider =
    FutureProvider.family<List<WordDeck>, String>(
  (ref, gameId) => ref.watch(deckRepositoryProvider).decksFor(
        locale: ref.watch(contentLocaleProvider),
        gameId: gameId,
      ),
);
