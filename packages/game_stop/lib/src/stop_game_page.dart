import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';

import 'screens/stop_game_over_screen.dart';
import 'screens/stop_playing_screen.dart';
import 'screens/stop_ready_screen.dart';
import 'screens/stop_round_result_screen.dart';
import 'screens/stop_setup_screen.dart';
import 'screens/stop_tallying_screen.dart';
import 'stop_providers.dart';

/// Ponto de entrada do jogo. O app monta esta pagina passando a mesa atual.
class StopGamePage extends ConsumerWidget {
  const StopGamePage({required this.roster, super.key, this.onExit});

  /// Jogadores cadastrados no app. O jogo nao sabe de onde eles vem.
  final List<Player> roster;

  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stopControllerProvider);

    return switch (state) {
      null => StopSetupScreen(roster: roster, onExit: onExit),
      final StopReady s => StopReadyScreen(state: s),
      final StopPlaying s => StopPlayingScreen(state: s),
      final StopTallying s => StopTallyingScreen(state: s),
      final StopRoundResult s => StopRoundResultScreen(state: s),
      final StopGameOver s => StopGameOverScreen(state: s, onExit: onExit),
    };
  }
}
