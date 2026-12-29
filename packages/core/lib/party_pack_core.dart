/// Regras de jogo do Party Pack.
///
/// Este pacote e Dart puro de proposito: nada aqui importa `package:flutter`.
/// Toda decisao de jogo (distribuicao de papeis, transicoes de estado,
/// pontuacao, reconhecimento de gesto) mora aqui e e coberta por testes que
/// rodam com `dart test`, sem emulador e sem widget tester.
library;

export 'src/content/deck_repository.dart';
export 'src/games/bomb/bomb_config.dart';
export 'src/games/bomb/bomb_engine.dart';
export 'src/games/bomb/bomb_round.dart';
export 'src/games/bomb/bomb_scoring.dart';
export 'src/games/bomb/bomb_state.dart';
export 'src/games/heads_up/heads_up_config.dart';
export 'src/games/heads_up/heads_up_engine.dart';
export 'src/games/heads_up/heads_up_state.dart';
export 'src/games/heads_up/heads_up_turn.dart';
export 'src/games/stop/stop_config.dart';
export 'src/games/stop/stop_engine.dart';
export 'src/games/stop/stop_round.dart';
export 'src/games/stop/stop_scoring.dart';
export 'src/games/stop/stop_state.dart';
export 'src/games/wavelength/spectrum_pair.dart';
export 'src/games/wavelength/wavelength_config.dart';
export 'src/games/wavelength/wavelength_engine.dart';
export 'src/games/wavelength/wavelength_round.dart';
export 'src/games/wavelength/wavelength_scoring.dart';
export 'src/games/wavelength/wavelength_state.dart';
export 'src/models/game_descriptor.dart';
export 'src/models/player.dart';
export 'src/models/word_deck.dart';
export 'src/random/randomizer.dart';
export 'src/sensors/tilt_gate.dart';
