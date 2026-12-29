import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../bomb_providers.dart';

/// Antes de acender o pavio: o tema da rodada e quem comeca segurando.
///
/// A rodada so comeca quando alguem toca o botao — dar o celular na mao de
/// alguem com a bomba ja correndo seria injusto com quem comeca.
class BombReadyScreen extends ConsumerWidget {
  const BombReadyScreen({required this.state, super.key});

  final BombReady state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final holder = state.firstHolder;

    return PartyScaffold(
      body: CenteredScrollView(
        children: [
          Text(
            'Rodada ${state.round.index + 1} de ${state.config.roundsToPlay}',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: Spacing.xl),
          Text('O tema é', style: theme.textTheme.titleMedium),
          const SizedBox(height: Spacing.sm),
          Text(
            state.round.category,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Spacing.xl),
          PlayerAvatar(id: holder.id, name: holder.name, radius: 36),
          const SizedBox(height: Spacing.md),
          Text('Começa com', style: theme.textTheme.titleMedium),
          const SizedBox(height: Spacing.xs),
          Text(
            holder.name,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Fale uma palavra do tema e passe o celular. Quem estiver '
            'segurando quando a bomba estourar não pontua.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
      footer: PartyButton(
        label: 'Acender o pavio',
        icon: Icons.local_fire_department_rounded,
        tone: PartyButtonTone.danger,
        onPressed: () => ref.read(bombControllerProvider.notifier).startRound(),
      ),
    );
  }
}
