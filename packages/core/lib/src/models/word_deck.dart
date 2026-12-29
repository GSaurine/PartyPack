import 'package:meta/meta.dart';

enum DeckDifficulty {
  easy,
  medium,
  hard;

  static DeckDifficulty parse(String? value) => DeckDifficulty.values
      .firstWhere((d) => d.name == value, orElse: () => DeckDifficulty.medium);
}

/// Um baralho de palavras, carregado de JSON nos assets.
///
/// O conteudo nunca e escrito em Dart: separar deck de codigo e o que permite
/// traduzir e ampliar os jogos sem recompilar a logica, e ja deixa a i18n
/// encaminhada porque cada deck declara seu [locale].
///
/// O [gameId] existe porque conteudo nao e intercambiavel entre jogos: o
/// Quem sou eu precisa de nomes proprios reconheciveis, a Bomba precisa de
/// temas amplos e o Wavelength de pares de opostos. Misturar estraga todos.
@immutable
class WordDeck {
  const WordDeck({
    required this.id,
    required this.gameId,
    required this.locale,
    required this.category,
    required this.difficulty,
    required this.words,
  });

  factory WordDeck.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('deck sem "id"');
    }
    final gameId = json['gameId'];
    if (gameId is! String || gameId.isEmpty) {
      throw FormatException('deck "$id" sem "gameId"');
    }
    final rawWords = json['words'];
    if (rawWords is! List || rawWords.length < 2) {
      throw FormatException('deck "$id" precisa de ao menos 2 palavras');
    }
    final words = <String>[];
    for (final word in rawWords) {
      if (word is! String || word.trim().isEmpty) {
        throw FormatException('deck "$id" tem uma palavra invalida: $word');
      }
      words.add(word.trim());
    }
    return WordDeck(
      id: id,
      gameId: gameId,
      locale: json['locale'] as String? ?? 'pt_BR',
      category: json['category'] as String? ?? id,
      difficulty: DeckDifficulty.parse(json['difficulty'] as String?),
      words: List.unmodifiable(words),
    );
  }

  final String id;

  /// Para qual jogo este baralho foi escrito, ex. `bomb`, `heads_up`.
  final String gameId;

  final String locale;
  final String category;
  final DeckDifficulty difficulty;
  final List<String> words;

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'locale': locale,
        'category': category,
        'difficulty': difficulty.name,
        'words': words,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is WordDeck && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'WordDeck($id, $gameId, ${words.length} palavras)';
}
