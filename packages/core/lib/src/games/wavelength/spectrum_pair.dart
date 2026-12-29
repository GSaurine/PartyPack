import 'package:meta/meta.dart';

/// Os dois extremos de um espectro, ex. "Frio ⟷ Quente".
///
/// No baralho o par vive como `"Frio;Quente"` dentro de `WordDeck.words` —
/// mesma decisao de reaproveitar `words` com outro significado que o Stop usa
/// para categorias. O parsing mora aqui, longe de `WordDeck`, e por isso pode
/// ser testado sem baralho e sem `Randomizer`.
@immutable
class SpectrumPair {
  const SpectrumPair({required this.left, required this.right});

  /// Le `"esquerda;direita"`.
  ///
  /// Lanca [FormatException] em qualquer outro formato: um par quebrado no
  /// JSON precisa falhar alto na carga do deck, nao virar tela vazia no meio
  /// da partida.
  factory SpectrumPair.parse(String raw) {
    final parts = raw.split(';');
    if (parts.length != 2) {
      throw FormatException('par de espectro precisa de um ";": "$raw"');
    }
    final left = parts[0].trim();
    final right = parts[1].trim();
    if (left.isEmpty || right.isEmpty) {
      throw FormatException('par de espectro com lado vazio: "$raw"');
    }
    return SpectrumPair(left: left, right: right);
  }

  final String left;
  final String right;

  String get raw => '$left;$right';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpectrumPair && other.left == left && other.right == right;

  @override
  int get hashCode => Object.hash(left, right);

  @override
  String toString() => 'SpectrumPair($left <-> $right)';
}
