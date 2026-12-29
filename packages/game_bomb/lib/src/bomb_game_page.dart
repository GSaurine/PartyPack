import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';

import 'bomb_providers.dart';
import 'screens/bomb_exploded_screen.dart';
import 'screens/bomb_game_over_screen.dart';
import 'screens/bomb_playing_screen.dart';
import 'screens/bomb_ready_screen.dart';
import 'screens/bomb_setup_screen.dart';

/// Ponto de entrada do jogo. O app monta esta pagina passando a mesa atual.
///
/// O `switch` e exaustivo porque [BombState] e `sealed`: um estado novo no
/// `core` quebra o build aqui ate ganhar a sua tela.
class BombGamePage extends ConsumerWidget {
  const BombGamePage({required this.roster, super.key, this.onExit});

  /// Jogadores cadastrados no app. O jogo nao sabe de onde eles vem.
  final List<Player> roster;

  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bombControllerProvider);

    return switch (state) {
      null => BombSetupScreen(roster: roster, onExit: onExit),
      final BombReady s => BombReadyScreen(state: s),
      final BombPlaying s => BombPlayingScreen(state: s),
      final BombExploded s => BombExplodedScreen(state: s),
      final BombGameOver s => BombGameOverScreen(state: s, onExit: onExit),
    };
  }
}
