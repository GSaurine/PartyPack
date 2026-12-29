import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import '../players/players_controller.dart';

/// Cadastro da mesa: adicionar, renomear, reordenar e remover.
///
/// Renomear sem perder a partida e proposital — o [Player.id] nao muda, so o
/// nome, entao papeis e votos ja registrados continuam valendo.
class PlayersScreen extends ConsumerStatefulWidget {
  const PlayersScreen({super.key});

  static const String route = '/players';

  @override
  ConsumerState<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends ConsumerState<PlayersScreen> {
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocus = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _add() {
    final name = _nameController.text;
    if (name.trim().isEmpty) return;
    ref.read(playersProvider.notifier).add(name);
    _nameController.clear();
    _nameFocus.requestFocus();
  }

  Future<void> _rename(String id, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Renomear'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nome'),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      ref.read(playersProvider.notifier).rename(id, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playersProvider);
    final controller = ref.read(playersProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jogadores'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        actions: [
          if (players.isNotEmpty)
            TextButton(
              onPressed: controller.clear,
              child: const Text('Limpar'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          focusNode: _nameFocus,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            hintText: 'Nome do jogador',
                            enabled: !controller.isFull,
                          ),
                          onSubmitted: (_) => _add(),
                        ),
                      ),
                      const SizedBox(width: Spacing.sm),
                      IconButton.filled(
                        onPressed: controller.isFull ? null : _add,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  if (controller.isFull)
                    Padding(
                      padding: const EdgeInsets.only(top: Spacing.sm),
                      child: Text(
                        'Máximo de ${PlayersController.maxPlayers} jogadores.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: Spacing.md),
                  Expanded(
                    child: players.isEmpty
                        ? Center(
                            child: Text(
                              'Adicione quem vai jogar.\n'
                              'A lista fica salva para a próxima vez.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          )
                        : ReorderableListView.builder(
                            itemCount: players.length,
                            onReorder: controller.reorder,
                            itemBuilder: (context, index) {
                              final player = players[index];
                              return Padding(
                                key: ValueKey(player.id),
                                padding: const EdgeInsets.only(
                                  bottom: Spacing.sm,
                                ),
                                child: ListTile(
                                  tileColor:
                                      theme.colorScheme.surfaceContainer,
                                  leading: PlayerAvatar(
                                    id: player.id,
                                    name: player.name,
                                  ),
                                  title: Text(player.name),
                                  onTap: () =>
                                      _rename(player.id, player.name),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Remover',
                                        icon: const Icon(
                                          Icons.close_rounded,
                                        ),
                                        onPressed: () =>
                                            controller.remove(player.id),
                                      ),
                                      ReorderableDragStartListener(
                                        index: index,
                                        child: const Icon(
                                          Icons.drag_handle_rounded,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
