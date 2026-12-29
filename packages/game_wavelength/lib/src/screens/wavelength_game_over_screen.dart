import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../wavelength_providers.dart';

/// Placar final.
///
/// Num jogo cooperativo o numero que importa e o da mesa, entao ele vem
/// primeiro; o placar individual so mostra o bonus de quem acertou em cheio.
class WavelengthGameOverScreen extends ConsumerWidget {
  const WavelengthGameOverScreen({
    required this.state,
    super.key,
    this.onExit,
  });

  final WavelengthGameOver state;
  final VoidCallback? onExit;

  /// Maximo que a mesa poderia ter feito, ignorando os bonus de alvo exato.
  int get _maxTeamScore => state.roundsPlayed * 4 * state.players.length;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(wavelengthControllerProvider.notifier);
    final table = state.finalStandings;

    return PartyScaffold(
      title: 'Fim de jogo',
      body: ListView(
        children: [
          const SizedBox(height: Spacing.md),
          Icon(
            Icons.emoji_events_rounded,
            size: 64,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: Spacing.md),
          Text(
            'Placar da mesa',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            '${state.teamScore} de $_maxTeamScore',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            '${state.roundsPlayed} rodadas',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: Spacing.xl),
          for (var i = 0; i < table.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SizedBox(
                width: 64,
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${i + 1}',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    PlayerAvatar(
                      id: table[i].id,
                      name: table[i].name,
                      radius: 16,
                    ),
                  ],
                ),
              ),
              title: Text(table[i].name),
              trailing: Text(
                '${table[i].score}',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PartyButton(
            label: 'Jogar de novo',
            icon: Icons.replay_rounded,
            onPressed: controller.playAgain,
          ),
          const SizedBox(height: Spacing.sm),
          PartyButton(
            label: 'Voltar ao menu',
            icon: Icons.home_rounded,
            tone: PartyButtonTone.neutral,
            onPressed: () {
              controller.reset();
              onExit?.call();
            },
          ),
        ],
      ),
    );
  }
}
