import 'package:flutter/material.dart';

import '../theme/party_theme.dart';

/// Botao principal das telas de jogo.
///
/// Existe para garantir alvo de toque grande e um icone opcional sem repetir
/// a mesma configuracao de estilo em cada tela.
class PartyButton extends StatelessWidget {
  const PartyButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.tone = PartyButtonTone.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final PartyButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (Color background, Color foreground) = switch (tone) {
      PartyButtonTone.primary => (scheme.primary, scheme.onPrimary),
      PartyButtonTone.danger => (PartyTheme.danger, Colors.white),
      PartyButtonTone.neutral => (
          scheme.surfaceContainerHighest,
          scheme.onSurface,
        ),
    };

    return FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
      ),
    );
  }
}

enum PartyButtonTone { primary, danger, neutral }
