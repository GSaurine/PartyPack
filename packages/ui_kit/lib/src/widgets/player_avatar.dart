import 'package:flutter/material.dart';

/// Circulo com as iniciais do jogador.
///
/// A cor sai do hash do id, nao do indice na lista: reordenar a mesa nao
/// troca a cor de ninguem.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    required this.id,
    required this.name,
    super.key,
    this.radius = 22,
    this.selected = false,
  });

  final String id;
  final String name;
  final double radius;
  final bool selected;

  static const List<Color> _palette = [
    Color(0xFF7C3AED),
    Color(0xFF2563EB),
    Color(0xFF059669),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF0891B2),
    Color(0xFF9333EA),
    Color(0xFF65A30D),
  ];

  static Color colorFor(String id) =>
      _palette[id.hashCode.abs() % _palette.length];

  static String initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(id);
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: Theme.of(context).colorScheme.primary, width: 3)
            : null,
      ),
      padding: const EdgeInsets.all(2),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        child: Text(
          initialsFor(name),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.7,
          ),
        ),
      ),
    );
  }
}
