import 'package:meta/meta.dart';

/// Contrato que todo jogo do pacote expoe para o menu.
///
/// O menu monta a lista a partir destes descritores, entao adicionar um jogo
/// novo nao exige tocar em nenhuma tela existente.
///
/// Note que nao ha `IconData` aqui: isso e um tipo do Flutter e este pacote
/// nao pode depender de Flutter. O descritor carrega um [iconId] textual e a
/// camada de UI faz o mapeamento para o icone concreto.
@immutable
class GameDescriptor {
  const GameDescriptor({
    required this.id,
    required this.title,
    required this.tagline,
    required this.route,
    required this.iconId,
    required this.minPlayers,
    required this.maxPlayers,
  }) : assert(minPlayers <= maxPlayers, 'minPlayers deve ser <= maxPlayers');

  final String id;
  final String title;
  final String tagline;

  /// Rota do go_router, ex. `/games/bomb`.
  final String route;

  /// Chave logica do icone, resolvida em `ui_kit`.
  final String iconId;

  final int minPlayers;
  final int maxPlayers;

  bool supportsPlayerCount(int count) =>
      count >= minPlayers && count <= maxPlayers;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is GameDescriptor && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'GameDescriptor($id)';
}
