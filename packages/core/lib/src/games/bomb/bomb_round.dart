import 'package:meta/meta.dart';

/// Uma rodada de Bomba-relogio.
///
/// A [fuseDuration] so existe depois que a rodada comeca: e ela que a tela le
/// para armar o `Timer`, e e o unico dado que nunca pode ser exibido.
@immutable
class BombRound {
  const BombRound({
    required this.index,
    required this.category,
    required this.holderOrder,
    this.fuseDuration,
  });

  final int index;

  /// O tema que fica visivel o tempo todo, ex. "Animais que voam".
  final String category;

  /// Ids dos jogadores na ordem em que o celular circula, comecando por quem
  /// segura primeiro. E uma rotacao da mesa, nao um embaralhamento: na mesa
  /// real o celular anda para o lado.
  final List<String> holderOrder;

  /// Sorteada em `startRound` e escondida da UI. `null` enquanto a rodada
  /// ainda nao comecou.
  final Duration? fuseDuration;

  /// Quem esta com o celular apos [passes] passadas.
  String holderAt(int passes) => holderOrder[passes % holderOrder.length];

  BombRound withFuse(Duration fuse) => BombRound(
        index: index,
        category: category,
        holderOrder: holderOrder,
        fuseDuration: fuse,
      );

  @override
  String toString() => 'BombRound(#$index, "$category", '
      'pavio: ${fuseDuration?.inSeconds}s)';
}
