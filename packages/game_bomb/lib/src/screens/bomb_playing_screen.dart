import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../bomb_providers.dart';

/// Pavio queimando.
///
/// O `Timer` vive aqui, nao no engine: regra de jogo nao deveria depender de
/// relogio. A tela le [BombPlaying.fuseDuration] para armar o estouro e
/// **nunca** para desenhar tempo restante — a graca do jogo e nao saber.
class BombPlayingScreen extends ConsumerStatefulWidget {
  const BombPlayingScreen({required this.state, super.key});

  final BombPlaying state;

  @override
  ConsumerState<BombPlayingScreen> createState() => _BombPlayingScreenState();
}

class _BombPlayingScreenState extends ConsumerState<BombPlayingScreen> {
  static const Duration _tick = Duration(milliseconds: 250);

  Timer? _fuse;
  Timer? _ticker;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    // Armado uma vez so: passar o celular troca o estado, mas esta tela
    // continua montada e o pavio nao reinicia.
    _fuse = Timer(widget.state.fuseDuration, _explode);
    _ticker = Timer.periodic(_tick, (_) {
      if (!mounted) return;
      setState(() => _elapsed += _tick);
    });
  }

  @override
  void dispose() {
    _fuse?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  void _explode() {
    if (!mounted) return;
    _ticker?.cancel();
    unawaited(HapticFeedback.heavyImpact());
    ref.read(bombControllerProvider.notifier).explode();
  }

  void _pass() {
    unawaited(HapticFeedback.selectionClick());
    ref.read(bombControllerProvider.notifier).pass();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;

    return PartyScaffold(
      body: Column(
        children: [
          const SizedBox(height: Spacing.md),
          Text(
            'Com ${state.currentHolder.name}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            'Fale uma palavra do tema e passe',
            style: theme.textTheme.bodySmall,
          ),
          Expanded(
            child: Center(
              child: BombPulse(
                elapsed: _elapsed,
                child: Text(
                  state.round.category,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          Text(
            'Passe para ${state.nextHolder.name}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Spacing.sm),
        ],
      ),
      footer: PartyButton(
        label: 'Passar',
        icon: Icons.east_rounded,
        onPressed: _pass,
      ),
    );
  }
}
