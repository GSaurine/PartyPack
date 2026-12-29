import 'dart:math';

/// Fonte de aleatoriedade injetavel.
///
/// Nenhum ponto do `core` chama `Random()` direto. Toda decisao sorteada passa
/// por aqui, e os testes injetam [DefaultRandomizer] com semente fixa — e por
/// isso que "sortear o pavio da bomba" vira uma asercao deterministica.
abstract interface class Randomizer {
  int nextInt(int max);

  T pick<T>(List<T> items);

  List<T> shuffled<T>(List<T> items);
}

class DefaultRandomizer implements Randomizer {
  DefaultRandomizer([int? seed]) : _random = Random(seed);

  DefaultRandomizer.withRandom(this._random);

  final Random _random;

  @override
  int nextInt(int max) => _random.nextInt(max);

  @override
  T pick<T>(List<T> items) {
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'lista vazia');
    }
    return items[_random.nextInt(items.length)];
  }

  @override
  List<T> shuffled<T>(List<T> items) => [...items]..shuffle(_random);
}
