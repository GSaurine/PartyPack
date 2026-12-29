import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../heads_up_providers.dart';

class HeadsUpGameOverScreen extends ConsumerWidget {
  const HeadsUpGameOverScreen({required this.state, super.key, this.onExit});

  final HeadsUpGameOver state;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(headsUpControllerProvider.notifier);
    final table = state.finalStandings;
    final winners = state.winners;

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
            winners.length == 1 ? 'Vencedor' : 'Empate no topo',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            winners.map((p) => p.name).join(', '),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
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

          if (state.allCorrectWords.isNotEmpty) ...[
            const SizedBox(height: Spacing.lg),
            Text(
              'Acertadas na partida (${state.allCorrectWords.length})',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: Spacing.sm),
            Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: [
                for (final word in state.allCorrectWords)
                  Chip(label: Text(word)),
              ],
            ),
          ],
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
