import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../stop_providers.dart';

/// Cronometro rodando enquanto a mesa escreve.
///
/// O tempo e da tela, nao do engine: assim o `core` continua testavel sem
/// `fakeAsync`. Aqui, ao contrario do pavio da Bomba, ele **e** visivel — a
/// pressao do Stop vem justamente de ver o relogio andando.
class StopPlayingScreen extends ConsumerStatefulWidget {
  const StopPlayingScreen({required this.state, super.key});

  final StopPlaying state;

  @override
  ConsumerState<StopPlayingScreen> createState() => _StopPlayingScreenState();
}

class _StopPlayingScreenState extends ConsumerState<StopPlayingScreen> {
  Timer? _ticker;
  late Duration _remaining = widget.state.roundDuration;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining -= const Duration(seconds: 1));
      if (_remaining <= Duration.zero) {
        _remaining = Duration.zero;
        _ticker?.cancel();
        ref.read(stopControllerProvider.notifier).timeUp();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;

    return PartyScaffold(
      body: ListView(
        children: [
          const SizedBox(height: Spacing.md),
          Center(
            child: Text(
              'Letra ${state.round.letter}',
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          Center(
            child: CountdownRing(
              remaining: _remaining,
              total: state.roundDuration,
              size: 180,
            ),
          ),
          const SizedBox(height: Spacing.lg),
          for (final category in state.round.categories)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.edit_note_rounded),
              title: Text(category),
            ),
        ],
      ),
      footer: PartyButton(
        label: 'Parou!',
        icon: Icons.pan_tool_rounded,
        tone: PartyButtonTone.danger,
        onPressed: () => ref.read(stopControllerProvider.notifier).callStop(),
      ),
    );
  }
}
