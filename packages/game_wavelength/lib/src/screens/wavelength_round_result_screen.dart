import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../wavelength_providers.dart';

/// Alvo e palpite lado a lado, com os pontos que a mesa levou.
class WavelengthRoundResultScreen extends ConsumerWidget {
  const WavelengthRoundResultScreen({required this.state, super.key});

  final WavelengthRoundResult state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pair = state.pair;

    return PartyScaffold(
      title: 'Rodada ${state.round.index + 1}',
      body: ListView(
        children: [
          const SizedBox(height: Spacing.md),
          SpectrumDial(
            left: pair.left,
            right: pair.right,
            target: state.target,
            guess: state.guess,
            height: 110,
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            state.isBullseye
                ? 'Em cheio!'
                : 'Errou por ${state.distance} pontos de escala',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            '+${state.sharedPoints} para a mesa',
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: state.sharedPoints > 0
                  ? PartyTheme.success
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (state.isBullseye)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: Text(
                '+${WavelengthScoring.bullseyeBonus} extra para '
                '${state.clueGiver.name}, que deu a dica.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: Spacing.xl),
          for (final player in standings(state.players))
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: PlayerAvatar(
                id: player.id,
                name: player.name,
                radius: 16,
              ),
              title: Text(player.name),
              subtitle: Text('+${state.pointsOf(player.id)} nesta rodada'),
              trailing: Text(
                '${player.score}',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      footer: PartyButton(
        label: state.isLastRound ? 'Ver placar final' : 'Próxima rodada',
        icon: state.isLastRound
            ? Icons.emoji_events_rounded
            : Icons.arrow_forward_rounded,
        onPressed: () =>
            ref.read(wavelengthControllerProvider.notifier).nextRound(),
      ),
    );
  }
}
