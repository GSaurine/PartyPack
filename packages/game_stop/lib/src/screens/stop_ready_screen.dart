import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../stop_providers.dart';

/// A letra e as categorias, com o cronometro ainda parado.
///
/// A letra aparece direto: nao e segredo de ninguem, entao nao ha "segure
/// para ver" aqui. O que a mesa precisa e de tempo para pegar papel e caneta.
class StopReadyScreen extends ConsumerWidget {
  const StopReadyScreen({required this.state, super.key});

  final StopReady state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return PartyScaffold(
      body: ListView(
        children: [
          const SizedBox(height: Spacing.md),
          Text(
            'Rodada ${state.round.index + 1} de ${state.config.roundsToPlay}',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'A letra é',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          Text(
            state.round.letter,
            textAlign: TextAlign.center,
            style: theme.textTheme.displayLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Categorias',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: Spacing.sm),
          for (var i = 0; i < state.round.categories.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                child: Text(
                  '${i + 1}',
                  style: theme.textTheme.labelMedium,
                ),
              ),
              title: Text(state.round.categories[i]),
            ),
          const SizedBox(height: Spacing.md),
          Text(
            'Papel e caneta na mão. Ao começar, o cronômetro de '
            '${state.config.roundDuration.inSeconds}s corre para todo mundo.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      footer: PartyButton(
        label: 'Começar a rodada',
        icon: Icons.timer_rounded,
        onPressed: () => ref.read(stopControllerProvider.notifier).startRound(),
      ),
    );
  }
}
