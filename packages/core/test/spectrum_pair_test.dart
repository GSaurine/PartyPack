import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

void main() {
  group('SpectrumPair.parse', () {
    test('le os dois lados de um par valido', () {
      final pair = SpectrumPair.parse('Frio;Quente');
      expect(pair.left, 'Frio');
      expect(pair.right, 'Quente');
    });

    test('apara espacos em volta de cada lado', () {
      final pair = SpectrumPair.parse(' Barato ; Caro ');
      expect(pair, const SpectrumPair(left: 'Barato', right: 'Caro'));
    });

    test('recusa par sem ";"', () {
      expect(
        () => SpectrumPair.parse('Frio Quente'),
        throwsFormatException,
      );
    });

    test('recusa par com ";" a mais', () {
      expect(
        () => SpectrumPair.parse('Frio;Morno;Quente'),
        throwsFormatException,
      );
    });

    test('recusa lado vazio dos dois lados', () {
      expect(() => SpectrumPair.parse(';Quente'), throwsFormatException);
      expect(() => SpectrumPair.parse('Frio;'), throwsFormatException);
      expect(() => SpectrumPair.parse('Frio;   '), throwsFormatException);
    });

    test('raw faz o caminho de volta', () {
      expect(SpectrumPair.parse('Feio;Bonito').raw, 'Feio;Bonito');
    });

    test('igualdade e por valor', () {
      expect(
        SpectrumPair.parse('Cedo;Tarde'),
        const SpectrumPair(left: 'Cedo', right: 'Tarde'),
      );
    });
  });
}
