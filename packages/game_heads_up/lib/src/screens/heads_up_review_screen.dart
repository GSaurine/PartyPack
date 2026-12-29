import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../heads_up_providers.dart';

/// Fim do turno: o que passou, com chance de corrigir.
///
/// Toda a lista e editavel de proposito. O acelerometro erra — um tranco ao
/// baixar o celular vira "acertei" — e sem uma forma de desfazer a mesa para
/// de confiar no placar e o jogo acaba ali.
class HeadsUpReviewScreen extends ConsumerWidget {
  const HeadsUpReviewScreen({required this.state, super.key});

  final HeadsUpTurnReview state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(headsUpControllerProvider.notifier);
    final turn = state.turn;

    return PartyScaffold(
      title: 'Turno de ${state.currentPlayer.name}',
      body: ListView(
        children: [
          const SizedBox(height: Spacing.sm),
          Center(
            child: Column(
              children: [
                Text(
                  '${state.turnScore}',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text(
                  state.turnScore == 1 ? 'ponto' : 'pontos',
                  style: theme.textTheme.titleMedium,
                ),
                if (state.finishedByExhaustion)
                  Padding(
                    padding: const EdgeInsets.only(top: Spacing.sm),
                    child: Text(
                      'Zerou a categoria antes do tempo!',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: PartyTheme.success),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.lg),

          if (turn.attempts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Spacing.xl),
              child: Text(
                'Nenhuma carta respondida neste turno.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${turn.correctCount} de ${turn.attempts.length}',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'toque para corrigir',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
            for (var i = 0; i < turn.attempts.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: _AttemptTile(
                  attempt: turn.attempts[i],
                  onToggle: () => controller.flipAttempt(i),
                ),
              ),
          ],
        ],
      ),
      footer: PartyButton(
        label: state.isLastTurn ? 'Ver placar final' : 'Próximo jogador',
        icon: state.isLastTurn
            ? Icons.emoji_events_rounded
            : Icons.arrow_forward_rounded,
        onPressed: controller.nextTurn,
      ),
    );
  }
}

class _AttemptTile extends StatelessWidget {
  const _AttemptTile({required this.attempt, required this.onToggle});

  final WordAttempt attempt;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCorrect = attempt.isCorrect;

    return ListTile(
      onTap: onToggle,
      tileColor: isCorrect
          ? PartyTheme.success.withValues(alpha: 0.12)
          : theme.colorScheme.surfaceContainerHighest,
      leading: Icon(
        isCorrect ? Icons.check_circle_rounded : Icons.remove_circle_outline,
        color: isCorrect
            ? PartyTheme.success
            : theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(
        attempt.word,
        style: TextStyle(
          fontWeight: isCorrect ? FontWeight.w700 : FontWeight.w400,
          decoration: isCorrect ? null : TextDecoration.lineThrough,
          color: isCorrect ? null : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Text(
        isCorrect ? '+1' : '—',
        style: theme.textTheme.titleMedium,
      ),
    );
  }
}
