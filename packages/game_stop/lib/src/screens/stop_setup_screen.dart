import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../stop_providers.dart';

/// Configuracao da partida: baralho de categorias, quantas por rodada,
/// duracao e numero de rodadas.
class StopSetupScreen extends ConsumerStatefulWidget {
  const StopSetupScreen({required this.roster, super.key, this.onExit});

  final List<Player> roster;
  final VoidCallback? onExit;

  @override
  ConsumerState<StopSetupScreen> createState() => _StopSetupScreenState();
}

class _StopSetupScreenState extends ConsumerState<StopSetupScreen> {
  String? _deckId;
  int _categories = 5;
  int _seconds = 90;
  int _rounds = 4;

  void _start(WordDeck deck) {
    final config = StopConfig(
      players: widget.roster,
      deckId: deck.id,
      categoriesPerRound: _categories,
      roundDuration: Duration(seconds: _seconds),
      roundsToPlay: _rounds,
    );
    ref.read(stopControllerProvider.notifier).start(config: config, deck: deck);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.roster.length < StopConfig.minPlayers) {
      return _NotEnoughPlayers(
        current: widget.roster.length,
        onExit: widget.onExit,
      );
    }

    final decks = ref.watch(stopDecksProvider);

    return PartyScaffold(
      title: 'Stop / Adedonha',
      leading: widget.onExit == null
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: widget.onExit,
            ),
      body: decks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _DeckError(error: error, ref: ref),
        data: (available) => _buildForm(context, available),
      ),
      footer: decks.maybeWhen(
        data: (available) {
          final deck = _selectedDeck(available);
          return PartyButton(
            label: 'Começar partida',
            icon: Icons.play_arrow_rounded,
            onPressed: deck == null ? null : () => _start(deck),
          );
        },
        orElse: () => const SizedBox.shrink(),
      ),
    );
  }

  WordDeck? _selectedDeck(List<WordDeck> available) {
    if (available.isEmpty) return null;
    for (final deck in available) {
      if (deck.id == _deckId) return deck;
    }
    return available.first;
  }

  Widget _buildForm(BuildContext context, List<WordDeck> available) {
    final theme = Theme.of(context);
    final selected = _selectedDeck(available);
    final maxCategories = selected?.words.length ?? 0;

    return ListView(
      children: [
        _SectionLabel('Mesa (${widget.roster.length} jogadores)'),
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
        const _SectionLabel('Lista de categorias'),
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
              '${selected.words.length} categorias disponíveis',
              style: theme.textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: Spacing.lg),
        const _SectionLabel('Categorias por rodada'),
        _NumberChips(
          values: [
            for (final value in const [3, 4, 5, 6, 8])
              if (value <= maxCategories) value,
          ],
          selected: _categories,
          onSelected: (value) => setState(() => _categories = value),
        ),
        const SizedBox(height: Spacing.lg),
        const _SectionLabel('Tempo da rodada (segundos)'),
        _NumberChips(
          values: const [60, 90, 120, 180],
          selected: _seconds,
          onSelected: (value) => setState(() => _seconds = value),
        ),
        const SizedBox(height: Spacing.lg),
        const _SectionLabel('Rodadas'),
        _NumberChips(
          values: const [2, 4, 6, 8],
          selected: _rounds,
          onSelected: (value) => setState(() => _rounds = value),
        ),
        const SizedBox(height: Spacing.md),
        Text(
          'As respostas ficam no papel: o app sorteia, cronometra e conduz a '
          'conferência. Quem julga é a mesa.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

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

class _NumberChips extends StatelessWidget {
  const _NumberChips({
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

class _NotEnoughPlayers extends StatelessWidget {
  const _NotEnoughPlayers({required this.current, this.onExit});

  final int current;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) => PartyScaffold(
        title: 'Stop / Adedonha',
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.group_add_rounded, size: 64),
              const SizedBox(height: Spacing.md),
              Text(
                'O Stop precisa de ao menos '
                '${StopConfig.minPlayers} jogadores.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                'A mesa tem $current no momento.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        footer: onExit == null
            ? null
            : PartyButton(
                label: 'Cadastrar jogadores',
                icon: Icons.person_add_rounded,
                onPressed: onExit,
              ),
      );
}

class _DeckError extends StatelessWidget {
  const _DeckError({required this.error, required this.ref});

  final Object error;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48),
            const SizedBox(height: Spacing.md),
            const Text('Não consegui carregar as categorias.'),
            const SizedBox(height: Spacing.sm),
            Text('$error', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Spacing.md),
            OutlinedButton(
              onPressed: () => ref.invalidate(stopDecksProvider),
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
}
