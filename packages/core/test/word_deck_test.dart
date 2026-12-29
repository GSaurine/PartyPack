import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

void main() {
  group('WordDeck.fromJson', () {
    test('le um deck valido', () {
      final deck = WordDeck.fromJson({
        'id': 'lugares',
        'gameId': 'bomb',
        'locale': 'pt_BR',
        'category': 'Lugares',
        'difficulty': 'hard',
        'words': ['praia', ' montanha ', 'deserto'],
      });

      expect(deck.id, 'lugares');
      expect(deck.gameId, 'bomb');
      expect(deck.difficulty, DeckDifficulty.hard);
      expect(deck.words, ['praia', 'montanha', 'deserto']);
    });

    test('difficulty desconhecida cai em medium', () {
      final deck = WordDeck.fromJson({
        'id': 'x',
        'gameId': 'bomb',
        'words': ['a', 'b'],
        'difficulty': 'impossivel',
      });
      expect(deck.difficulty, DeckDifficulty.medium);
    });

    test('recusa deck sem id', () {
      expect(
        () => WordDeck.fromJson({
          'gameId': 'bomb',
          'words': ['a', 'b'],
        }),
        throwsFormatException,
      );
    });

    test('recusa deck sem gameId', () {
      expect(
        () => WordDeck.fromJson({
          'id': 'x',
          'words': ['a', 'b'],
        }),
        throwsFormatException,
      );
    });

    test('recusa deck com menos de duas palavras', () {
      expect(
        () => WordDeck.fromJson({
          'id': 'x',
          'gameId': 'bomb',
          'words': ['a'],
        }),
        throwsFormatException,
      );
    });

    test('recusa palavra vazia', () {
      expect(
        () => WordDeck.fromJson({
          'id': 'x',
          'gameId': 'bomb',
          'words': ['a', '   '],
        }),
        throwsFormatException,
      );
    });

    test('toJson e fromJson fazem round-trip', () {
      const original = WordDeck(
        id: 'x',
        gameId: 'heads_up',
        locale: 'en',
        category: 'Test',
        difficulty: DeckDifficulty.easy,
        words: ['a', 'b'],
      );
      final copy = WordDeck.fromJson(original.toJson());
      expect(copy.toJson(), equals(original.toJson()));
    });
  });
}
