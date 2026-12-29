import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../bomb_providers.dart';

/// Estourou. Mostra em qual mao e quem pontuou.
class BombExplodedScreen extends ConsumerWidget {
  const BombExplodedScreen({required this.state, super.key});

  final BombExploded state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final holder = state.holder;

    return PartyScaffold(
      body: ListView(
        children: [
          const SizedBox(height: Spacing.lg),
          Text(
            '💥',
            textAlign: TextAlign.center,
            style: theme.textTheme.displayLarge,
          ),
          const SizedBox(height: Spacing.md),
          Text(
            '${holder.name} segurava!',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: PartyTheme.danger,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            'Tema: ${state.round.category}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: Spacing.xl),
          Text(
            '+${BombScoring.survivorPoints} para quem escapou',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: Spacing.sm),
          for (final player in state.survivors)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: PlayerAvatar(
                id: player.id,
                name: player.name,
                radius: 16,
              ),
              title: Text(player.name),
              trailing: Text(
                '+${state.points[player.id] ?? 0}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: PartyTheme.success,
                ),
              ),
            ),
          const Divider(height: Spacing.xl),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: PlayerAvatar(id: holder.id, name: holder.name, radius: 16),
            title: Text(holder.name),
            subtitle: const Text('Ficou com a bomba'),
            trailing: Text('+0', style: theme.textTheme.titleMedium),
          ),
        ],
      ),
      footer: PartyButton(
        label: state.isLastRound ? 'Ver placar final' : 'Próxima rodada',
        icon: state.isLastRound
            ? Icons.emoji_events_rounded
            : Icons.arrow_forward_rounded,
        onPressed: () => ref.read(bombControllerProvider.notifier).nextRound(),
      ),
    );
  }
}
