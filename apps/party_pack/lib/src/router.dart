import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_bomb/game_bomb.dart';
import 'package:game_heads_up/game_heads_up.dart';
import 'package:game_stop/game_stop.dart';
import 'package:game_wavelength/game_wavelength.dart';
import 'package:go_router/go_router.dart';

import 'players/players_controller.dart';
import 'screens/home_screen.dart';
import 'screens/players_screen.dart';

final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: HomeScreen.route,
    routes: [
      GoRoute(
        path: HomeScreen.route,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: PlayersScreen.route,
        builder: (context, state) => const PlayersScreen(),
      ),
      GoRoute(
        path: headsUpDescriptor.route,
        builder: (context, state) => const _HeadsUpRoute(),
      ),
      GoRoute(
        path: bombDescriptor.route,
        builder: (context, state) => const _BombRoute(),
      ),
      GoRoute(
        path: stopDescriptor.route,
        builder: (context, state) => const _StopRoute(),
      ),
      GoRoute(
        path: wavelengthDescriptor.route,
        builder: (context, state) => const _WavelengthRoute(),
      ),
    ],
  );
});

/// Injeta a mesa no jogo e diz para onde "sair" leva.
///
/// Os pacotes de jogo nao importam `go_router` nem sabem da existencia do
/// menu: recebem a lista de jogadores e um callback de saida.
class _HeadsUpRoute extends ConsumerWidget {
  const _HeadsUpRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) => HeadsUpGamePage(
        roster: ref.watch(playersProvider),
        onExit: () => context.go(HomeScreen.route),
      );
}

class _BombRoute extends ConsumerWidget {
  const _BombRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) => BombGamePage(
        roster: ref.watch(playersProvider),
        onExit: () => context.go(HomeScreen.route),
      );
}

class _StopRoute extends ConsumerWidget {
  const _StopRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) => StopGamePage(
        roster: ref.watch(playersProvider),
        onExit: () => context.go(HomeScreen.route),
      );
}

class _WavelengthRoute extends ConsumerWidget {
  const _WavelengthRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) => WavelengthGamePage(
        roster: ref.watch(playersProvider),
        onExit: () => context.go(HomeScreen.route),
      );
}
