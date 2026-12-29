import 'package:party_pack_core/party_pack_core.dart';

/// Ficha do jogo lida pelo menu do app.
const GameDescriptor bombDescriptor = GameDescriptor(
  id: 'bomb',
  title: 'Bomba-relógio',
  tagline: 'A bomba passa de mão em mão. Ninguém sabe quando estoura.',
  route: '/games/bomb',
  iconId: 'bomb',
  minPlayers: 3,
  maxPlayers: 12,
);
