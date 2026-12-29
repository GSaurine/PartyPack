import 'package:flutter/material.dart';

/// Conteudo centralizado quando sobra espaco, rolavel quando falta.
///
/// Existe porque a maioria das telas de jogo e uma coluna curta que fica
/// bonita centralizada — e que estoura assim que a altura encolhe. E encolher
/// e comum: o celular vira de lado no meio da mesa, alguem usa fonte grande
/// nas acessibilidades, um telefone velho tem tela baixa. `Column` puro joga
/// um `RenderFlex overflowed` na cara do jogador nessas horas; este widget
/// rola em vez disso.
///
/// Serve de corpo do [PartyScaffold]. Nao aceita [Expanded] entre os
/// [children] — em altura ilimitada nao existe "o resto do espaco".
class CenteredScrollView extends StatelessWidget {
  const CenteredScrollView({
    required this.children,
    super.key,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            // O minimo garante a centralizacao quando cabe; o maximo continua
            // livre, entao o conteudo alto simplesmente rola.
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: crossAxisAlignment,
              children: children,
            ),
          ),
        ),
      );
}
