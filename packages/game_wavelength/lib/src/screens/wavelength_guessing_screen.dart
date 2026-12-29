import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../wavelength_providers.dart';

/// A mesa arrasta um unico palpite. O alvo nao aparece aqui.
class WavelengthGuessingScreen extends ConsumerStatefulWidget {
  const WavelengthGuessingScreen({required this.state, super.key});

  final WavelengthGuessing state;

  @override
  ConsumerState<WavelengthGuessingScreen> createState() =>
      _WavelengthGuessingScreenState();
}

class _WavelengthGuessingScreenState
    extends ConsumerState<WavelengthGuessingScreen> {
  /// Comeca no meio: qualquer outro ponto inicial ja seria uma sugestao.
  int _guess = 50;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;
    final pair = state.pair;

    return PartyScaffold(
      title: 'Onde está o alvo?',
      body: CenteredScrollView(
        children: [
          Text(
            'Dica de ${state.clueGiver.name}',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Spacing.xl),
          SpectrumDial(
            left: pair.left,
            right: pair.right,
            guess: _guess,
            onGuessChanged: (value) => setState(() => _guess = value),
            height: 120,
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Arraste na barra até o ponto que a mesa decidir.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
      footer: PartyButton(
        label: 'Confirmar palpite',
        icon: Icons.check_rounded,
        onPressed: () =>
            ref.read(wavelengthControllerProvider.notifier).submitGuess(_guess),
      ),
    );
  }
}
