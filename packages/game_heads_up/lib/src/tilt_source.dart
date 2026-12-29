import 'dart:async';

import 'package:party_pack_core/party_pack_core.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// De onde vem os gestos de inclinacao.
///
/// Interface, e nao a classe concreta, porque o acelerometro nao existe em
/// todo lugar: no navegador e no desktop o jogo cai para os botoes de toque, e
/// os testes injetam uma fonte falsa sem tocar em plugin nenhum.
abstract interface class TiltSource {
  /// Gestos ja filtrados por histerese — um por movimento.
  Stream<TiltGesture> get gestures;

  /// Rearma a trava. Chamado ao comecar um turno.
  void reset();

  Future<void> dispose();
}

/// Implementacao sobre o acelerometro do aparelho.
///
/// O trabalho aqui e so converter a leitura crua em angulo e passar para o
/// [TiltGate]. Toda a decisao de "isto e um gesto ou nao" fica no `core`.
class AccelerometerTiltSource implements TiltSource {
  AccelerometerTiltSource({
    TiltGate? gate,
    Stream<AccelerometerEvent>? events,
    Duration samplingPeriod = const Duration(milliseconds: 100),
  }) : _gate = gate ?? TiltGate() {
    final source =
        events ?? accelerometerEventStream(samplingPeriod: samplingPeriod);
    _subscription = source.listen(_onEvent, onError: _controller.addError);
  }

  final TiltGate _gate;
  final StreamController<TiltGesture> _controller =
      StreamController<TiltGesture>.broadcast();
  StreamSubscription<AccelerometerEvent>? _subscription;

  void _onEvent(AccelerometerEvent event) {
    final degrees = tiltDegreesFromAcceleration(
      x: event.x,
      y: event.y,
      z: event.z,
    );
    final gesture = _gate.update(degrees);
    if (gesture != null && !_controller.isClosed) {
      _controller.add(gesture);
    }
  }

  @override
  Stream<TiltGesture> get gestures => _controller.stream;

  @override
  void reset() => _gate.reset();

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    await _controller.close();
  }
}

/// Fonte inerte, para quando nao ha acelerometro (web, desktop) ou em teste.
class NoopTiltSource implements TiltSource {
  const NoopTiltSource();

  @override
  Stream<TiltGesture> get gestures => const Stream<TiltGesture>.empty();

  @override
  void reset() {}

  @override
  Future<void> dispose() async {}
}
