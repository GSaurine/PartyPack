import 'package:party_pack_core/party_pack_core.dart';

/// Mesa padrao dos testes: 5 jogadores com ids estaveis.
List<Player> testPlayers([int count = 5]) => [
      for (var i = 0; i < count; i++)
        Player(id: 'p$i', name: 'Jogador ${i + 1}'),
    ];

/// Aleatoriedade previsivel: `pick` e `shuffled` sempre devolvem o primeiro
/// item / a lista intacta. Deixa os testes de fluxo lerem sem aritmetica.
class IdentityRandomizer implements Randomizer {
  const IdentityRandomizer();

  @override
  int nextInt(int max) => 0;

  @override
  T pick<T>(List<T> items) => items.first;

  @override
  List<T> shuffled<T>(List<T> items) => List<T>.from(items);
}
