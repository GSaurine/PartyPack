import '../models/word_deck.dart';

/// De onde vem os baralhos de palavras.
///
/// O `core` declara a interface; quem sabe ler `AssetBundle` e o app. Essa
/// inversao de dependencia e o que permite testar os jogos com um deck fixo
/// em memoria, sem tocar em assets nem em `rootBundle`.
abstract interface class DeckRepository {
  /// Baralhos disponiveis para um jogo, no idioma pedido.
  Future<List<WordDeck>> decksFor({
    required String locale,
    required String gameId,
  });

  Future<WordDeck> deckById(String id);
}

/// Implementacao em memoria, util em testes e em previews de widget.
class InMemoryDeckRepository implements DeckRepository {
  const InMemoryDeckRepository(this._decks);

  final List<WordDeck> _decks;

  @override
  Future<List<WordDeck>> decksFor({
    required String locale,
    required String gameId,
  }) async =>
      _decks
          .where((d) => d.locale == locale && d.gameId == gameId)
          .toList(growable: false);

  @override
  Future<WordDeck> deckById(String id) async {
    for (final deck in _decks) {
      if (deck.id == id) return deck;
    }
    throw StateError('deck "$id" nao encontrado');
  }
}
