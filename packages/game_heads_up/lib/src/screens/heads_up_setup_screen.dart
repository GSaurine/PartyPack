import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../heads_up_providers.dart';

class HeadsUpSetupScreen extends ConsumerStatefulWidget {
  const HeadsUpSetupScreen({required this.roster, super.key, this.onExit});

  final List<Player> roster;
  final VoidCallback? onExit;

  @override
  ConsumerState<HeadsUpSetupScreen> createState() => _HeadsUpSetupScreenState();
}

class _HeadsUpSetupScreenState extends ConsumerState<HeadsUpSetupScreen> {
  String? _deckId;
  int _seconds = 60;
  int _turnsPerPlayer = 1;
  bool _passCostsPoint = false;

  void _start(WordDeck deck) {
    ref.read(headsUpControllerProvider.notifier).start(
          config: HeadsUpConfig(
            players: widget.roster,
            deckId: deck.id,
            roundDuration: Duration(seconds: _seconds),
            turnsPerPlayer: _turnsPerPlayer,
            passCostsPoint: _passCostsPoint,
          ),
          deck: deck,
        );
  }

  WordDeck? _selectedDeck(List<WordDeck> available) {
    if (available.isEmpty) return null;
    for (final deck in available) {
      if (deck.id == _deckId) return deck;
    }
    return available.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.roster.isEmpty) {
      return PartyScaffold(
        title: 'Quem sou eu',
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.group_add_rounded, size: 64),
              const SizedBox(height: Spacing.md),
              Text(
                'Cadastre pelo menos um jogador.',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
        footer: widget.onExit == null
            ? null
            : PartyButton(
                label: 'Cadastrar jogadores',
                icon: Icons.person_add_rounded,
                onPressed: widget.onExit,
              ),
      );
    }

    final decks = ref.watch(headsUpDecksProvider);

    return PartyScaffold(
      title: 'Quem sou eu',
      leading: widget.onExit == null
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: widget.onExit,
            ),
      body: decks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48),
              const SizedBox(height: Spacing.md),
              const Text('Não consegui carregar as categorias.'),
              const SizedBox(height: Spacing.sm),
              Text('$error', style: theme.textTheme.bodySmall),
              const SizedBox(height: Spacing.md),
              OutlinedButton(
                onPressed: () => ref.invalidate(headsUpDecksProvider),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
        data: (available) => _buildForm(context, available),
      ),
      footer: decks.maybeWhen(
        data: (available) {
          final deck = _selectedDeck(available);
          return PartyButton(
            label: 'Começar',
            icon: Icons.play_arrow_rounded,
            onPressed: deck == null ? null : () => _start(deck),
          );
        },
        orElse: () => const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildForm(BuildContext context, List<WordDeck> available) {
    final theme = Theme.of(context);
    final selected = _selectedDeck(available);

    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(Spacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(
                supportsMotionSensors
                    ? Icons.screen_rotation_rounded
                    : Icons.touch_app_rounded,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  supportsMotionSensors
                      ? 'Celular na testa, tela para a mesa. Incline para '
                          'baixo se acertar, para cima para passar.'
                      : 'Sem acelerômetro aqui: toque na metade direita da '
                          'tela para acertar e na esquerda para passar.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Spacing.lg),

        _Label('Quem joga (${widget.roster.length})'),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            for (final player in widget.roster)
              Chip(
                avatar: PlayerAvatar(
                  id: player.id,
                  name: player.name,
                  radius: 12,
                ),
                label: Text(player.name),
              ),
          ],
        ),
        const SizedBox(height: Spacing.lg),

        _Label('Categoria'),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            for (final deck in available)
              ChoiceChip(
                label: Text(deck.category),
                selected: deck.id == selected?.id,
                onSelected: (_) => setState(() => _deckId = deck.id),
              ),
          ],
        ),
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(top: Spacing.sm),
            child: Text(
              '${selected.words.length} cartas',
              style: theme.textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: Spacing.lg),

        _Label('Tempo por turno (segundos)'),
        _Chips(
          values: const [30, 45, 60, 90],
          selected: _seconds,
          onSelected: (v) => setState(() => _seconds = v),
        ),
        const SizedBox(height: Spacing.lg),

        _Label('Turnos por jogador'),
        _Chips(
          values: const [1, 2, 3],
          selected: _turnsPerPlayer,
          onSelected: (v) => setState(() => _turnsPerPlayer = v),
        ),
        const SizedBox(height: Spacing.md),

        SwitchListTile.adaptive(
          value: _passCostsPoint,
          onChanged: (v) => setState(() => _passCostsPoint = v),
          title: const Text('Passar custa 1 ponto'),
          subtitle: const Text(
            'Desligado, passar só custa tempo. Ligado, o jogo fica bem mais '
            'difícil.',
          ),
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.sm),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
}

class _Chips extends StatelessWidget {
  const _Chips({
    required this.values,
    required this.selected,
    required this.onSelected,
  });

  final List<int> values;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Spacing.sm,
        children: [
          for (final value in values)
            ChoiceChip(
              label: Text('$value'),
              selected: value == selected,
              onSelected: (_) => onSelected(value),
            ),
        ],
      );
}
