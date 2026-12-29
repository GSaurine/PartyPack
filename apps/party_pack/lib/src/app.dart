import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_pack_ui/party_pack_ui.dart';

import 'router.dart';
import 'settings/theme_controller.dart';

class PartyPackApp extends ConsumerWidget {
  const PartyPackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Party Pack',
      debugShowCheckedModeBanner: false,
      theme: PartyTheme.light(),
      darkTheme: PartyTheme.dark(),
      themeMode: ref.watch(themeModeControllerProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
