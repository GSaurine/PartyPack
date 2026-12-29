import 'package:flutter/material.dart';

import '../theme/party_theme.dart';

/// Scaffold padrao das telas de jogo: largura maxima para nao esticar em
/// tablet e web, padding consistente e uma area fixa de acoes no rodape.
class PartyScaffold extends StatelessWidget {
  const PartyScaffold({
    required this.body,
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.footer,
    this.backgroundColor,
    this.maxContentWidth = 560,
  });

  final Widget body;
  final String? title;
  final Widget? leading;
  final List<Widget>? actions;

  /// Botoes principais, sempre visiveis no rodape.
  final Widget? footer;

  final Color? backgroundColor;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: title == null && leading == null && actions == null
          ? null
          : AppBar(
              title: title == null ? null : Text(title!),
              leading: leading,
              actions: actions,
              backgroundColor: backgroundColor,
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: body),
                  if (footer != null) ...[
                    const SizedBox(height: Spacing.md),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
