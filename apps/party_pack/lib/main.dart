import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_providers/party_pack_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app.dart';
import 'src/data/asset_deck_repository.dart';
import 'src/data/preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // As duas dependencias de plataforma do app sao resolvidas aqui e injetadas
  // como override. Nenhum pacote de jogo conhece `SharedPreferences` nem
  // `rootBundle` — e por isso que todos eles rodam em teste sem mock nenhum.
  final preferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        deckRepositoryProvider.overrideWithValue(AssetDeckRepository()),
      ],
      child: const PartyPackApp(),
    ),
  );
}
