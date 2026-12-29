import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';

import 'heads_up_providers.dart';
import 'screens/heads_up_game_over_screen.dart';
import 'screens/heads_up_playing_screen.dart';
import 'screens/heads_up_ready_screen.dart';
import 'screens/heads_up_review_screen.dart';
import 'screens/heads_up_setup_screen.dart';

/// Ponto de entrada do Quem sou eu.
///
/// O `switch` sobre o estado selado e exaustivo: um estado
/// novo no `core` quebra este arquivo ate ganhar tela.
class HeadsUpGamePage extends ConsumerWidget {
  const HeadsUpGamePage({required this.roster, super.key, this.onExit});

  final List<Player> roster;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(headsUpControllerProvider);

    return switch (state) {
      null => HeadsUpSetupScreen(roster: roster, onExit: onExit),
      final HeadsUpReady s => HeadsUpReadyScreen(state: s, onExit: onExit),
      final HeadsUpPlaying s => HeadsUpPlayingScreen(state: s),
      final HeadsUpTurnReview s => HeadsUpReviewScreen(state: s),
      final HeadsUpGameOver s =>
        HeadsUpGameOverScreen(state: s, onExit: onExit),
    };
  }
}
