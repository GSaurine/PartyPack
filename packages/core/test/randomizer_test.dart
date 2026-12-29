import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

void main() {
  group('DefaultRandomizer', () {
    test('com a mesma semente produz a mesma sequencia', () {
      final a = DefaultRandomizer(7);
      final b = DefaultRandomizer(7);
      final seqA = List.generate(20, (_) => a.nextInt(100));
      final seqB = List.generate(20, (_) => b.nextInt(100));
      expect(seqA, equals(seqB));
    });

    test('shuffled nao muta a lista original', () {
      final original = ['a', 'b', 'c', 'd', 'e'];
      final copy = [...original];
      DefaultRandomizer(1).shuffled(original);
      expect(original, equals(copy));
    });

    test('shuffled preserva todos os elementos', () {
      final original = List.generate(30, (i) => i);
      final shuffled = DefaultRandomizer(3).shuffled(original);
      expect(shuffled.toSet(), equals(original.toSet()));
      expect(shuffled, hasLength(original.length));
    });

    test('pick em lista vazia lanca ArgumentError', () {
      expect(() => DefaultRandomizer(1).pick(<int>[]), throwsArgumentError);
    });
  });
}
