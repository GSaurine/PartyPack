import 'dart:math' as math;

/// Gesto reconhecido a partir da inclinacao do aparelho.
enum TiltGesture {
  /// Topo do aparelho girado para o chao — no Quem sou eu, "acertei".
  down,

  /// Topo girado para o teto — "passo essa".
  up,
}

/// Converte a leitura crua do acelerometro no angulo de inclinacao do aparelho.
///
/// Com o celular parado, o acelerometro le o vetor gravidade no referencial do
/// aparelho. O eixo Z aponta para fora da tela, entao:
///
/// * tela na vertical (celular na testa, posicao neutra) -> z ~ 0   -> 0 grau
/// * tela virada para o teto                             -> z ~ +g  -> +90
/// * tela virada para o chao                             -> z ~ -g  -> -90
///
/// Normalizar pela magnitude do vetor deixa o resultado independente da escala
/// do sensor e resistente a sacudidas leves.
double tiltDegreesFromAcceleration({
  required double x,
  required double y,
  required double z,
}) {
  final magnitude = math.sqrt(x * x + y * y + z * z);
  if (magnitude < 1e-6) return 0;
  final ratio = (z / magnitude).clamp(-1.0, 1.0);
  return math.asin(ratio) * 180 / math.pi;
}

/// Transforma um fluxo continuo de angulos em gestos discretos.
///
/// O problema que isto resolve: sem histerese, um unico movimento gera dezenas
/// de eventos enquanto o angulo cruza o limiar, e a pessoa "acerta" a mesma
/// palavra vinte vezes. A trava so rearma quando o aparelho volta perto da
/// horizontal — exatamente o que a pessoa faz naturalmente ao recolocar o
/// celular na testa.
///
/// Isto e Dart puro de proposito: a parte dificil do acelerometro fica
/// testavel sem sensor, sem plugin e sem aparelho.
class TiltGate {
  TiltGate({
    this.triggerDegrees = 45,
    this.releaseDegrees = 20,
  }) : assert(
          releaseDegrees < triggerDegrees,
          'o angulo de rearme precisa ser menor que o de disparo',
        );

  /// A partir de quantos graus um gesto e reconhecido.
  final double triggerDegrees;

  /// Abaixo de quantos graus a trava rearma.
  final double releaseDegrees;

  bool _isArmed = true;

  /// `true` quando o proximo cruzamento de limiar gera um gesto.
  bool get isArmed => _isArmed;

  /// Alimenta um novo angulo. Devolve o gesto reconhecido, ou `null`.
  TiltGesture? update(double degrees) {
    if (!_isArmed) {
      if (degrees.abs() <= releaseDegrees) {
        _isArmed = true;
      }
      return null;
    }

    if (degrees <= -triggerDegrees) {
      _isArmed = false;
      return TiltGesture.down;
    }
    if (degrees >= triggerDegrees) {
      _isArmed = false;
      return TiltGesture.up;
    }
    return null;
  }

  /// Rearma a trava. Chamado ao comecar um turno novo.
  void reset() => _isArmed = true;
}
