import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../stop_providers.dart';

/// Tabela categoria x jogador com os pontos da rodada.
///
/// A tabela rola na horizontal em vez de encolher a fonte: com 8 jogadores e
/// 8 categorias nao ha tela de celular que caiba tudo legivel.
class StopRoundResultScreen extends ConsumerWidget {
  const StopRoundResultScreen({required this.state, super.key});

  final StopRoundResult state;

  /// Uma linha da tabela: os pontos daquela categoria, jogador a jogador.
  DataRow _categoryRow(String category) {
    final points = StopScoring.pointsForCategory(
      state.round,
      state.config,
      category,
    );
    return DataRow(
      cells: [
        DataCell(Text(category)),
        for (final player in state.players)
          DataCell(Text('${points[player.id] ?? 0}')),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return PartyScaffold(
      title: 'Rodada ${state.round.index + 1}',
      body: ListView(
        children: [
          Text(
            'Letra ${state.round.letter}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: Spacing.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: Spacing.lg,
              columns: [
                const DataColumn(label: Text('Categoria')),
                for (final player in state.players)
                  DataColumn(label: Text(player.name), numeric: true),
              ],
              rows: [
                for (final category in state.round.categories)
                  _categoryRow(category),
                DataRow(
                  cells: [
                    const DataCell(
                      Text(
                        'Total',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    for (final player in state.players)
                      DataCell(
                        Text(
                          '${state.pointsOf(player.id)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Placar da partida',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: Spacing.sm),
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
        onPressed: () => ref.read(stopControllerProvider.notifier).nextRound(),
      ),
    );
  }
}
