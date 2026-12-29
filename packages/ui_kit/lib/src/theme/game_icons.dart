import 'package:flutter/material.dart';

/// Traduz o `iconId` textual de um `GameDescriptor` para um icone concreto.
///
/// O `core` nao pode conhecer `IconData` (e um tipo do Flutter), entao o
/// mapeamento vive aqui. Um id desconhecido cai num icone neutro em vez de
/// quebrar o menu.
abstract final class GameIcons {
  static const Map<String, IconData> _byId = {
    'heads_up': Icons.psychology_alt_rounded,
    'bomb': Icons.local_fire_department_rounded,
    'stop': Icons.abc_rounded,
    'touch_picker': Icons.touch_app_rounded,
    'wavelength': Icons.tune_rounded,
    'charades': Icons.theater_comedy_rounded,
  };

  static IconData resolve(String iconId) =>
      _byId[iconId] ?? Icons.casino_rounded;
}
