/// Quem sou eu (Heads Up).
///
/// O celular fica na testa com a tela virada para a mesa. Inclinar para baixo
/// marca acerto, para cima passa a palavra.
///
/// A parte interessante — transformar leitura de acelerometro em gesto sem
/// disparar vinte vezes no mesmo movimento — mora no `core`, em Dart puro
/// (`TiltGate`). Aqui so existe o encanamento: assinar o stream do sensor e
/// alimentar a trava.
library;

export 'src/heads_up_descriptor.dart';
export 'src/heads_up_game_page.dart';
export 'src/heads_up_providers.dart';
export 'src/tilt_source.dart';
