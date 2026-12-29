import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../heads_up_providers.dart';

/// "Ponha o celular na testa" e a contagem de 3 a 1.
///
/// A contagem existe por um motivo pratico: sem ela, o turno comeca enquanto
/// a pessoa ainda esta levando o celular ate a testa e ja perde duas cartas.
class HeadsUpReadyScreen extends ConsumerStatefulWidget {
  const HeadsUpReadyScreen({required this.state, super.key, this.onExit});

  final HeadsUpReady state;
  final VoidCallback? onExit;

  @override
  ConsumerState<HeadsUpReadyScreen> createState() => _HeadsUpReadyScreenState();
}

class _HeadsUpReadyScreenState extends ConsumerState<HeadsUpReadyScreen> {
  Timer? _countdown;
  int? _remaining;

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  void _beginCountdown() {
    setState(() => _remaining = 3);
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final next = (_remaining ?? 1) - 1;
      if (next <= 0) {
        timer.cancel();
        ref.read(headsUpControllerProvider.notifier).beginTurn();
        return;
      }
      unawaited(HapticFeedback.lightImpact());
      setState(() => _remaining = next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;
    final counting = _remaining != null;

    if (counting) {
      return Scaffold(
        backgroundColor: theme.colorScheme.primary,
        body: Center(
          child: Text(
            '$_remaining',
            style: TextStyle(
              fontSize: 160,
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onPrimary,
            ),
          ),
        ),
      );
    }

    return PartyScaffold(
      title: 'Rodada ${state.roundNumber}',
      leading: widget.onExit == null
          ? null
          : IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                ref.read(headsUpControllerProvider.notifier).reset();
                widget.onExit?.call();
              },
            ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PlayerAvatar(
              id: state.currentPlayer.id,
              name: state.currentPlayer.name,
              radius: 48,
            ),
            const SizedBox(height: Spacing.lg),
            Text('É a vez de', style: theme.textTheme.titleMedium),
            const SizedBox(height: Spacing.xs),
            Text(
              state.currentPlayer.name,
              textAlign: TextAlign.center,
              style: theme.textTheme.displaySmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: Spacing.xl),
            Container(
              padding: const EdgeInsets.all(Spacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    supportsMotionSensors
                        ? 'Celular na testa, tela virada para a mesa.'
                        : 'Segure o celular virado para a mesa.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: Spacing.sm),
                  Text(
                    supportsMotionSensors
                        ? 'Incline para baixo = acertou · '
                            'para cima = passa'
                        : 'Toque à direita = acertou · à esquerda = passa',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.md),
            Text(
              '${state.config.roundDuration.inSeconds} segundos',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      footer: PartyButton(
        label: 'Estou pronto',
        icon: Icons.play_arrow_rounded,
        onPressed: _beginCountdown,
      ),
    );
  }
}
