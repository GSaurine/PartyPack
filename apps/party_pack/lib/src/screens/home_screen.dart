import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../game_registry.dart';
import '../players/players_controller.dart';
import '../settings/theme_controller.dart';
import 'players_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const String route = '/';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final players = ref.watch(playersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Party Pack'),
        actions: [
          IconButton(
            tooltip: 'Tema',
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            onPressed: () => ref
                .read(themeModeControllerProvider.notifier)
                .toggle(theme.brightness),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(Spacing.md),
              children: [
                _RosterCard(players: players),
                const SizedBox(height: Spacing.lg),
                Text(
                  'Jogos',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Spacing.sm),
                for (final game in gameCatalog)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Spacing.sm),
                    child: _GameCard(
                      game: game,
                      playerCount: players.length,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RosterCard extends StatelessWidget {
  const _RosterCard({required this.players});

  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => context.go(PlayersScreen.route),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      players.isEmpty
                          ? 'Nenhum jogador ainda'
                          : '${players.length} na mesa',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      players.isEmpty
                          ? 'Toque para cadastrar quem vai jogar.'
                          : players.map((p) => p.name).join(', '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game, required this.playerCount});

  final GameDescriptor game;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playable = game.supportsPlayerCount(playerCount);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => context.go(game.route),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  GameIcons.resolve(game.iconId),
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(game.tagline, style: theme.textTheme.bodySmall),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      playable
                          ? '${game.minPlayers}–${game.maxPlayers} jogadores'
                          : 'Precisa de ${game.minPlayers} a '
                              '${game.maxPlayers} jogadores',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: playable
                            ? theme.colorScheme.onSurfaceVariant
                            : PartyTheme.danger,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
