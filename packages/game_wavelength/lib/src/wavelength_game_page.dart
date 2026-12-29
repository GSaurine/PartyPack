import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';

import 'screens/wavelength_dealing_screen.dart';
import 'screens/wavelength_game_over_screen.dart';
import 'screens/wavelength_guessing_screen.dart';
import 'screens/wavelength_revealing_screen.dart';
import 'screens/wavelength_round_result_screen.dart';
import 'screens/wavelength_setup_screen.dart';
import 'wavelength_providers.dart';

/// Ponto de entrada do jogo. O app monta esta pagina passando a mesa atual.
class WavelengthGamePage extends ConsumerWidget {
  const WavelengthGamePage({required this.roster, super.key, this.onExit});

  /// Jogadores cadastrados no app. O jogo nao sabe de onde eles vem.
  final List<Player> roster;

  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wavelengthControllerProvider);

    return switch (state) {
      null => WavelengthSetupScreen(roster: roster, onExit: onExit),
      final WavelengthDealing s => WavelengthDealingScreen(state: s),
      final WavelengthRevealing s => WavelengthRevealingScreen(state: s),
      final WavelengthGuessing s => WavelengthGuessingScreen(state: s),
      final WavelengthRoundResult s => WavelengthRoundResultScreen(state: s),
      final WavelengthGameOver s =>
        WavelengthGameOverScreen(state: s, onExit: onExit),
    };
  }
}
