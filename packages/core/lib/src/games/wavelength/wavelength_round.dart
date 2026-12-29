import 'package:meta/meta.dart';

import 'spectrum_pair.dart';

/// Uma rodada de Wavelength: um espectro, um alvo escondido e um palpite.
@immutable
class WavelengthRound {
  const WavelengthRound({
    required this.index,
    required this.pair,
    required this.target,
    required this.clueGiverId,
    this.guess,
  });

  final int index;
  final SpectrumPair pair;

  /// Posicao do alvo na escala 0-100. So quem da a dica pode ver.
  final int target;

  /// Quem viu o alvo e da a dica em voz alta.
  final String clueGiverId;

  /// Palpite unico da mesa. `null` ate a mesa confirmar.
  final int? guess;

  /// Distancia entre alvo e palpite. `null` enquanto ninguem chutou.
  int? get distance => guess == null ? null : (target - guess!).abs();

  WavelengthRound withGuess(int guess) => WavelengthRound(
        index: index,
        pair: pair,
        target: target,
        clueGiverId: clueGiverId,
        guess: guess,
      );

  @override
  String toString() =>
      'WavelengthRound(#$index, $pair, alvo: $target, palpite: $guess)';
}
