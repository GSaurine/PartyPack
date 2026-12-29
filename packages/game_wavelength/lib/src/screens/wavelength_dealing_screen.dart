import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../wavelength_providers.dart';

/// "Passe o celular para quem vai dar a dica." Nada de alvo na tela.
class WavelengthDealingScreen extends ConsumerWidget {
  const WavelengthDealingScreen({required this.state, super.key});

  final WavelengthDealing state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final player = state.clueGiver;

    return PartyScaffold(
      body: CenteredScrollView(
        children: [
          Text(
            'Rodada ${state.round.index + 1} de ${state.config.roundsToPlay}',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: Spacing.xl),
          PlayerAvatar(id: player.id, name: player.name, radius: 44),
          const SizedBox(height: Spacing.lg),
          Text('Passe o celular para', style: theme.textTheme.titleMedium),
          const SizedBox(height: Spacing.xs),
          Text(
            player.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Spacing.xl),
          Text(
            'Só ${player.name} vê o alvo. A dica é falada em voz alta, e a '
            'mesa decide o palpite junto.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
      footer: PartyButton(
        label: 'Sou ${player.name}',
        icon: Icons.visibility_rounded,
        onPressed: () =>
            ref.read(wavelengthControllerProvider.notifier).reveal(),
      ),
    );
  }
}
