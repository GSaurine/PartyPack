import 'package:party_pack_core/party_pack_core.dart';

/// Ficha do jogo lida pelo menu do app.
const GameDescriptor stopDescriptor = GameDescriptor(
  id: 'stop',
  title: 'Stop / Adedonha',
  tagline: 'Sorteia a letra. Corre contra o tempo.',
  route: '/games/stop',
  iconId: 'stop',
  minPlayers: 2,
  maxPlayers: 12,
);
