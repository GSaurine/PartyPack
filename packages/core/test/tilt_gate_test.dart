import 'package:party_pack_core/party_pack_core.dart';
import 'package:test/test.dart';

void main() {
  group('tiltDegreesFromAcceleration', () {
    test('celular na vertical (na testa) e a posicao neutra', () {
      // Gravidade toda no eixo X: paisagem em pe, tela apontando para frente.
      expect(
        tiltDegreesFromAcceleration(x: 9.8, y: 0, z: 0),
        closeTo(0, 0.5),
      );
    });

    test('tela virada para o chao da angulo negativo', () {
      expect(
        tiltDegreesFromAcceleration(x: 0, y: 0, z: -9.8),
        closeTo(-90, 0.5),
      );
    });

    test('tela virada para o teto da angulo positivo', () {
      expect(
        tiltDegreesFromAcceleration(x: 0, y: 0, z: 9.8),
        closeTo(90, 0.5),
      );
    });

    test('a escala do sensor nao importa, so a direcao', () {
      final forte = tiltDegreesFromAcceleration(x: 0, y: 7, z: -7);
      final fraco = tiltDegreesFromAcceleration(x: 0, y: 0.7, z: -0.7);
      expect(forte, closeTo(fraco, 0.001));
      expect(forte, closeTo(-45, 0.5));
    });

    test('leitura degenerada nao explode', () {
      expect(tiltDegreesFromAcceleration(x: 0, y: 0, z: 0), 0);
    });
  });

  group('TiltGate', () {
    test('reconhece inclinar para baixo como acerto', () {
      final gate = TiltGate();
      expect(gate.update(0), isNull);
      expect(gate.update(-30), isNull, reason: 'ainda abaixo do limiar');
      expect(gate.update(-60), TiltGesture.down);
    });

    test('reconhece inclinar para cima como passe', () {
      final gate = TiltGate();
      expect(gate.update(60), TiltGesture.up);
    });

    test('um unico movimento nao dispara duas vezes', () {
      final gate = TiltGate();
      expect(gate.update(-60), TiltGesture.down);
      // O celular continua inclinado enquanto a pessoa completa o gesto.
      expect(gate.update(-70), isNull);
      expect(gate.update(-85), isNull);
      expect(gate.update(-60), isNull);
    });

    test('so rearma quando o celular volta perto da horizontal', () {
      final gate = TiltGate()..update(-60);
      expect(gate.isArmed, isFalse);

      expect(gate.update(-30), isNull, reason: 'ainda longe do rearme');
      expect(gate.isArmed, isFalse);

      expect(gate.update(-10), isNull, reason: 'rearma sem gerar gesto');
      expect(gate.isArmed, isTrue);

      expect(gate.update(-60), TiltGesture.down, reason: 'segundo gesto');
    });

    test('acerto e passe alternam sem travar', () {
      final gate = TiltGate();
      final gestos = <TiltGesture>[];
      // Sequencia realista: desce, volta, sobe, volta, desce.
      for (final angulo in [-60.0, -10.0, 70.0, 5.0, -55.0]) {
        final gesto = gate.update(angulo);
        if (gesto != null) gestos.add(gesto);
      }
      expect(
        gestos,
        [TiltGesture.down, TiltGesture.up, TiltGesture.down],
      );
    });

    test('tremor dentro da zona neutra nao gera nada', () {
      final gate = TiltGate();
      for (final angulo in [0.0, 8.0, -12.0, 3.0, -6.0, 15.0]) {
        expect(gate.update(angulo), isNull);
      }
    });

    test('limiares customizados sao respeitados', () {
      final gate = TiltGate(triggerDegrees: 30, releaseDegrees: 10);
      expect(gate.update(-25), isNull);
      expect(gate.update(-35), TiltGesture.down);
      expect(gate.update(-15), isNull);
      expect(gate.isArmed, isFalse);
      expect(gate.update(-5), isNull);
      expect(gate.isArmed, isTrue);
    });

    test('rearme menor que o disparo e obrigatorio', () {
      expect(
        () => TiltGate(triggerDegrees: 20, releaseDegrees: 30),
        throwsA(isA<AssertionError>()),
      );
    });

    test('reset rearma manualmente', () {
      final gate = TiltGate()..update(-60);
      expect(gate.isArmed, isFalse);
      gate.reset();
      expect(gate.isArmed, isTrue);
    });
  });
}
