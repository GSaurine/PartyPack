import 'package:game_bomb/game_bomb.dart';
import 'package:game_heads_up/game_heads_up.dart';
import 'package:game_stop/game_stop.dart';
import 'package:game_wavelength/game_wavelength.dart';
import 'package:party_pack_core/party_pack_core.dart';

/// Catalogo de jogos do app.
///
/// Adicionar um jogo novo e: criar o pacote, exportar um [GameDescriptor] e
/// acrescentar uma linha aqui mais uma rota. O menu se monta sozinho a partir
/// desta lista — nenhuma tela existente e editada.
const List<GameDescriptor> gameCatalog = <GameDescriptor>[
  headsUpDescriptor,
  bombDescriptor,
  stopDescriptor,
  wavelengthDescriptor,
];
