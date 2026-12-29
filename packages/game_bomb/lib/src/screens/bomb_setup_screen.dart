import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../bomb_providers.dart';

/// Configuracao da partida: baralho de temas, rodadas e faixa do pavio.
class BombSetupScreen extends ConsumerStatefulWidget {
  const BombSetupScreen({required this.roster, super.key, this.onExit});

  final List<Player> roster;
  final VoidCallback? onExit;

  @override
  ConsumerState<BombSetupScreen> createState() => _BombSetupScreenState();
}

class _BombSetupScreenState extends ConsumerState<BombSetupScreen> {
  String? _deckId;
  int _rounds = 5;
  RangeValues _fuse = const RangeValues(20, 70);

  void _start(WordDeck deck) {
    final config = BombConfig(
      players: widget.roster,
      deckId: deck.id,
      fuseMin: Duration(seconds: _fuse.start.round()),
      fuseMax: Duration(seconds: _fuse.end.round()),
      roundsToPlay: _rounds,
    );
    ref.read(bombControllerProvider.notifier).start(config: config, deck: deck);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.roster.length < BombConfig.minPlayers) {
      return _NotEnoughPlayers(
        current: widget.roster.length,
        onExit: widget.onExit,
      );
    }

    final decks = ref.watch(bombDecksProvider);

    return PartyScaffold(
      title: 'Bomba-relógio',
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
        const _SectionLabel('Temas'),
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
              '${selected.words.length} temas de rodada',
              style: theme.textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: Spacing.lg),
        const _SectionLabel('Rodadas'),
        Wrap(
          spacing: Spacing.sm,
          children: [
            for (final value in const [3, 5, 8, 10])
              ChoiceChip(
                label: Text('$value'),
                selected: value == _rounds,
                onSelected: (_) => setState(() => _rounds = value),
              ),
          ],
        ),
        const SizedBox(height: Spacing.lg),
        _SectionLabel(
          'Pavio: entre ${_fuse.start.round()}s e ${_fuse.end.round()}s',
        ),
        RangeSlider(
          values: _fuse,
          min: BombConfig.minFuse.inSeconds.toDouble(),
          max: 150,
          divisions: 28,
          labels: RangeLabels(
            '${_fuse.start.round()}s',
            '${_fuse.end.round()}s',
          ),
          onChanged: (values) {
            // Faixa minima de 5s: com min == max o pavio vira cronometro, que
            // e exatamente o que este jogo nao pode ter.
            if (values.end - values.start < 5) return;
            setState(() => _fuse = values);
          },
        ),
        Text(
          'A duração é sorteada dentro dessa faixa a cada rodada, e ninguém '
          'vê quanto falta.',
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

class _NotEnoughPlayers extends StatelessWidget {
  const _NotEnoughPlayers({required this.current, this.onExit});

  final int current;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) => PartyScaffold(
        title: 'Bomba-relógio',
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.group_add_rounded, size: 64),
              const SizedBox(height: Spacing.md),
              Text(
                'A Bomba-relógio precisa de ao menos '
                '${BombConfig.minPlayers} jogadores.',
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
            const Text('Não consegui carregar os temas.'),
            const SizedBox(height: Spacing.sm),
            Text('$error', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Spacing.md),
            OutlinedButton(
              onPressed: () => ref.invalidate(bombDecksProvider),
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
}
