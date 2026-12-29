import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Instancia de [SharedPreferences], resolvida no `main` e injetada aqui.
///
/// Deixar isso como override em vez de um `FutureProvider` mantem todo o resto
/// do app sincrono — nenhuma tela precisa lidar com "ainda carregando" so para
/// ler uma preferencia.
final Provider<SharedPreferences> sharedPreferencesProvider =
    Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'Sobrescreva sharedPreferencesProvider no ProviderScope.',
  ),
);
