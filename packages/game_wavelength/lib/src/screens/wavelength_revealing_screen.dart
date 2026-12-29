import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../wavelength_providers.dart';

/// O alvo so aparece enquanto o dedo esta na tela, via [HoldToReveal].
class WavelengthRevealingScreen extends ConsumerStatefulWidget {
  const WavelengthRevealingScreen({required this.state, super.key});

  final WavelengthRevealing state;

  @override
  ConsumerState<WavelengthRevealingScreen> createState() =>
      _WavelengthRevealingScreenState();
}

class _WavelengthRevealingScreenState
    extends ConsumerState<WavelengthRevealingScreen> {
  /// So libera o "ja vi" depois que a pessoa realmente olhou.
  bool _hasSeen = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;
    final pair = state.pair;

    return PartyScaffold(
      body: Column(
        children: [
          const SizedBox(height: Spacing.md),
          Text(state.clueGiver.name, style: theme.textTheme.titleLarge),
          const SizedBox(height: Spacing.md),
          Expanded(
            child: HoldToReveal(
              onRevealStart: () {
                if (!_hasSeen) setState(() => _hasSeen = true);
              },
              hidden: _Card(
                color: theme.colorScheme.surfaceContainerHighest,
                child: CenteredScrollView(
                  children: [
                    Icon(
                      Icons.touch_app_rounded,
                      size: 56,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: Spacing.md),
                    Text(
                      'Segure para ver o alvo',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: Spacing.lg),
                    SpectrumDial(
                      left: pair.left,
                      right: pair.right,
                      height: 72,
                    ),
                  ],
                ),
              ),
              revealed: _Card(
                color: theme.colorScheme.primaryContainer,
                child: CenteredScrollView(
                  children: [
                    Text(
                      'O alvo está aqui',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: Spacing.lg),
                    SpectrumDial(
                      left: pair.left,
                      right: pair.right,
                      target: state.target,
                      height: 96,
                    ),
                    const SizedBox(height: Spacing.lg),
                    Text(
                      'Dê uma dica em voz alta que aponte para esse ponto. '
                      'Sem números, sem gestos.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      footer: PartyButton(
        label: _hasSeen ? 'Já dei a dica' : 'Segure o card primeiro',
        icon: Icons.arrow_forward_rounded,
        tone: _hasSeen ? PartyButtonTone.primary : PartyButtonTone.neutral,
        onPressed: _hasSeen
            ? () => ref.read(wavelengthControllerProvider.notifier).conceal()
            : null,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, required this.color});

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(Spacing.lg),
        child: child,
      );
}
