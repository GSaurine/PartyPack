import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../stop_providers.dart';

/// Conferencia: uma categoria por vez, um jogador por vez.
///
/// Passa o celular e registra uma decisao por vez. O app nao le a folha de
/// ninguem: quem decide se a resposta vale e a mesa, em voz alta.
class StopTallyingScreen extends ConsumerWidget {
  const StopTallyingScreen({required this.state, super.key});

  final StopTallying state;

  void _judge(WidgetRef ref, AnswerStatus status) {
    ref.read(stopControllerProvider.notifier).judge(
          playerId: state.currentPlayer.id,
          status: status,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final player = state.currentPlayer;

    return PartyScaffold(
      title: 'Conferência',
      // Rodape de tres botoes + corpo alto: com o celular deitado nao cabe.
      // Rolar e melhor do que esconder o nome de quem esta sendo julgado.
      body: CenteredScrollView(
        children: [
          LinearProgressIndicator(
            value: state.judgedCount / state.totalJudgments,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            '${state.judgedCount} de ${state.totalJudgments} respostas',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Letra ${state.round.letter}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            state.currentCategory,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Spacing.xl),
          PlayerAvatar(id: player.id, name: player.name, radius: 36),
          const SizedBox(height: Spacing.sm),
          Text(
            player.name,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: Spacing.md),
          Text(
            'O que ${player.name} escreveu?',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PartyButton(
            label: 'Vale e ninguém repetiu '
                '(+${state.config.uniqueAnswerPoints})',
            icon: Icons.star_rounded,
            onPressed: () => _judge(ref, AnswerStatus.valid),
          ),
          const SizedBox(height: Spacing.sm),
          PartyButton(
            label: 'Vale, mas repetiu '
                '(+${state.config.duplicateAnswerPoints})',
            icon: Icons.people_alt_rounded,
            tone: PartyButtonTone.neutral,
            onPressed: () => _judge(ref, AnswerStatus.duplicate),
          ),
          const SizedBox(height: Spacing.sm),
          PartyButton(
            label: 'Não vale (0)',
            icon: Icons.close_rounded,
            tone: PartyButtonTone.danger,
            onPressed: () => _judge(ref, AnswerStatus.invalid),
          ),
        ],
      ),
    );
  }
}
