import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:party_pack_core/party_pack_core.dart';

/// Le os baralhos dos assets do app.
///
/// Esta e a unica classe do projeto que conhece `rootBundle`. Todo o resto
/// depende da interface [DeckRepository] declarada no `core`.
///
/// Layout esperado dos assets:
///
/// ```
/// assets/decks/<locale>/<gameId>/index.json   -> ["animais.json", ...]
/// assets/decks/<locale>/<gameId>/animais.json
/// ```
class AssetDeckRepository implements DeckRepository {
  AssetDeckRepository({AssetBundle? bundle}) : _bundle = bundle;

  static const String _basePath = 'assets/decks';

  final AssetBundle? _bundle;

  /// Cache por locale+jogo: os decks nao mudam em tempo de execucao e reler o
  /// bundle a cada tela seria desperdicio.
  final Map<String, List<WordDeck>> _cache = {};

  AssetBundle get _assets => _bundle ?? rootBundle;

  @override
  Future<List<WordDeck>> decksFor({
    required String locale,
    required String gameId,
  }) async {
    final cacheKey = '$locale/$gameId';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final indexRaw =
        await _assets.loadString('$_basePath/$cacheKey/index.json');
    final fileNames = (jsonDecode(indexRaw) as List<dynamic>).cast<String>();

    final decks = <WordDeck>[];
    for (final fileName in fileNames) {
      final raw = await _assets.loadString('$_basePath/$cacheKey/$fileName');
      decks.add(WordDeck.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    }

    decks.sort((a, b) => a.category.compareTo(b.category));
    _cache[cacheKey] = List.unmodifiable(decks);
    return _cache[cacheKey]!;
  }

  @override
  Future<WordDeck> deckById(String id) async {
    for (final decks in _cache.values) {
      for (final deck in decks) {
        if (deck.id == id) return deck;
      }
    }
    throw StateError('deck "$id" nao esta carregado');
  }
}
