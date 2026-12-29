import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../wavelength_providers.dart';

/// Configuracao da partida: baralho de espectros e numero de rodadas.
class WavelengthSetupScreen extends ConsumerStatefulWidget {
  const WavelengthSetupScreen({required this.roster, super.key, this.onExit});

  final List<Player> roster;
  final VoidCallback? onExit;

  @override
  ConsumerState<WavelengthSetupScreen> createState() =>
      _WavelengthSetupScreenState();
}

class _WavelengthSetupScreenState extends ConsumerState<WavelengthSetupScreen> {
  String? _deckId;
  int _rounds = 6;

  void _start(WordDeck deck) {
    final config = WavelengthConfig(
      players: widget.roster,
      deckId: deck.id,
      roundsToPlay: _rounds,
    );
    ref
        .read(wavelengthControllerProvider.notifier)
        .start(config: config, deck: deck);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.roster.length < WavelengthConfig.minPlayers) {
      return _NotEnoughPlayers(
        current: widget.roster.length,
        onExit: widget.onExit,
      );
    }

    final decks = ref.watch(wavelengthDecksProvider);

    return PartyScaffold(
      title: 'Wavelength',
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
        const _SectionLabel('Espectros'),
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
        if (selected != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: Spacing.sm),
            child: Text(
              '${selected.words.length} espectros',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          _SpectrumPreview(deck: selected),
        ],
        const SizedBox(height: Spacing.lg),
        const _SectionLabel('Rodadas'),
        Wrap(
          spacing: Spacing.sm,
          children: [
            for (final value in const [4, 6, 8, 10])
              ChoiceChip(
                label: Text('$value'),
                selected: value == _rounds,
                onSelected: (_) => setState(() => _rounds = value),
              ),
          ],
        ),
        const SizedBox(height: Spacing.md),
        Text(
          'Todo mundo pontua junto: quem dá a dica vê o alvo, a mesa decide '
          'um palpite só e a pontuação vai para todos.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Um exemplo do baralho, so para a mesa entender o que vem pela frente.
class _SpectrumPreview extends StatelessWidget {
  const _SpectrumPreview({required this.deck});

  final WordDeck deck;

  @override
  Widget build(BuildContext context) {
    final pair = SpectrumPair.parse(deck.words.first);
    return SpectrumDial(left: pair.left, right: pair.right, height: 56);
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
        title: 'Wavelength',
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.group_add_rounded, size: 64),
              const SizedBox(height: Spacing.md),
              Text(
                'O Wavelength precisa de ao menos '
                '${WavelengthConfig.minPlayers} jogadores.',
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
            const Text('Não consegui carregar os espectros.'),
            const SizedBox(height: Spacing.sm),
            Text('$error', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Spacing.md),
            OutlinedButton(
              onPressed: () => ref.invalidate(wavelengthDecksProvider),
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
}
