import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_core/party_pack_core.dart';

import '../data/preferences.dart';

/// A mesa. Compartilhada por todos os jogos e persistida entre sessoes —
/// ninguem quer recadastrar seis nomes toda vez que abre o app.
final NotifierProvider<PlayersController, List<Player>> playersProvider =
    NotifierProvider<PlayersController, List<Player>>(PlayersController.new);

class PlayersController extends Notifier<List<Player>> {
  static const String _key = 'roster.players';
  static const int maxPlayers = 12;

  @override
  List<Player> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const [];
    try {
      final decoded = (jsonDecode(raw) as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(
            (json) => Player(
              id: json['id'] as String,
              name: json['name'] as String,
            ),
          )
          .toList(growable: false);
      return decoded;
    } on FormatException {
      // Dado corrompido nao deve impedir o app de abrir.
      return const [];
    }
  }

  bool get isFull => state.length >= maxPlayers;

  void add(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || isFull) return;
    _commit([
      ...state,
      Player(
        id: 'p${DateTime.now().microsecondsSinceEpoch}',
        name: trimmed,
      ),
    ]);
  }

  void rename(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _commit([
      for (final player in state)
        if (player.id == id) player.copyWith(name: trimmed) else player,
    ]);
  }

  void remove(String id) {
    _commit([
      for (final player in state)
        if (player.id != id) player,
    ]);
  }

  /// [newIndex] ja desconta o jogador retirado de [oldIndex], como o
  /// `onReorderItem` entrega.
  void reorder(int oldIndex, int newIndex) {
    final players = [...state];
    players.insert(newIndex, players.removeAt(oldIndex));
    _commit(players);
  }

  void clear() => _commit(const []);

  void _commit(List<Player> players) {
    state = List.unmodifiable(players);
    final encoded = jsonEncode([
      for (final player in players) {'id': player.id, 'name': player.name},
    ]);
    // Persistencia e efeito colateral: a UI ja reagiu ao novo `state`.
    unawaited(ref.read(sharedPreferencesProvider).setString(_key, encoded));
  }
}
