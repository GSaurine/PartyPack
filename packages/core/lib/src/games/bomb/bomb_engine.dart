import '../../models/player.dart';
import '../../models/word_deck.dart';
import '../../random/randomizer.dart';
import 'bomb_config.dart';
import 'bomb_round.dart';
import 'bomb_scoring.dart';
import 'bomb_state.dart';

/// Todas as transicoes de uma partida de Bomba-relogio.
///
/// Como nos outros jogos, o engine nao guarda estado: recebe um [BombState] e
/// devolve o proximo. O `Timer` do pavio e da tela — o engine so sorteia a
/// duracao e recebe [explode] quando o tempo acaba, o que o mantem testavel
/// sem `fakeAsync`.
class BombEngine {
  const BombEngine({required Randomizer random}) : _random = random;

  final Randomizer _random;

  /// Valida a mesa e prepara a primeira rodada.
  ///
  /// Lanca [BombConfigException] se a configuracao nao permite jogar.
  BombReady start({required BombConfig config, required WordDeck deck}) {
    final errors = config.validate();
    if (errors.isNotEmpty) {
      throw BombConfigException(errors);
    }
    if (deck.words.isEmpty) {
      throw ArgumentError.value(deck, 'deck', 'baralho vazio');
    }
    // Zera o placar: iniciar uma partida nao herda pontos de outra.
    final players = [
      for (final player in config.players) player.copyWith(score: 0),
    ];
    return _ready(
      config: config,
      players: players,
      deck: deck,
      index: 0,
      firstHolderId: _random.pick(players).id,
      used: const {},
    );
  }

  /// Sorteia o pavio e solta a bomba.
  ///
  /// A duracao vive so dentro do estado: nenhuma tela deve exibi-la, e por
  /// isso [BombPlaying.fuseDuration] esta documentado como "arme o Timer, nao
  /// desenhe o relogio".
  BombPlaying startRound(BombReady state) {
    final config = state.config;
    final span = config.fuseMax.inSeconds - config.fuseMin.inSeconds;
    final fuse = Duration(
      seconds: config.fuseMin.inSeconds + _random.nextInt(span + 1),
    );

    return BombPlaying(
      config: config,
      players: state.players,
      round: state.round.withFuse(fuse),
      usedCategories: state.usedCategories,
      passes: 0,
    );
  }

  /// Passou o celular para o lado.
  BombPlaying pass(BombPlaying state) => BombPlaying(
        config: state.config,
        players: state.players,
        round: state.round,
        usedCategories: state.usedCategories,
        passes: state.passes + 1,
      );

  /// O pavio acabou. Apura e aplica os pontos na mesma chamada, porque a
  /// rodada fecha aqui — nao ha nada para revisar depois.
  BombExploded explode(BombPlaying state) {
    final holderId = state.currentHolder.id;
    final points = BombScoring.pointsFor(state.players, holderId);

    return BombExploded(
      config: state.config,
      players: BombScoring.applyPoints(state.players, points),
      round: state.round,
      usedCategories: state.usedCategories,
      holderId: holderId,
      points: points,
    );
  }

  /// Proxima rodada, ou fim de jogo.
  ///
  /// Quem estourou nao recomeca segurando: o celular ja sai da mao dele.
  BombState nextRound(BombExploded state, {required WordDeck deck}) {
    final nextIndex = state.round.index + 1;
    if (nextIndex >= state.config.roundsToPlay) {
      return BombGameOver(
        config: state.config,
        players: state.players,
        roundsPlayed: state.config.roundsToPlay,
      );
    }

    final exploded = state.players.indexWhere((p) => p.id == state.holderId);
    final firstHolder = state.players[(exploded + 1) % state.players.length];

    return _ready(
      config: state.config,
      players: state.players,
      deck: deck,
      index: nextIndex,
      firstHolderId: firstHolder.id,
      used: state.usedCategories,
    );
  }

  /// Monta a rodada: sorteia a categoria e monta a fila da mesa.
  ///
  /// Categorias ja usadas sao evitadas; quando o baralho se esgota, o ciclo
  /// recomeca — mesmo compromisso do `usedWords` do Quem sou eu, repetir e
  /// melhor do que ficar sem conteudo no meio da partida.
  BombReady _ready({
    required BombConfig config,
    required List<Player> players,
    required WordDeck deck,
    required int index,
    required String firstHolderId,
    required Set<String> used,
  }) {
    var pool = deck.words.where((w) => !used.contains(w)).toList();
    var carried = used;
    if (pool.isEmpty) {
      pool = [...deck.words];
      carried = const {};
    }
    final category = _random.pick(pool);

    return BombReady(
      config: config,
      players: players,
      round: BombRound(
        index: index,
        category: category,
        holderOrder: _rotate(players, firstHolderId),
      ),
      usedCategories: {...carried, category},
    );
  }

  /// Ordem da mesa comecando por [firstHolderId]. O celular anda para o lado,
  /// entao a fila e uma rotacao — nunca um embaralhamento.
  static List<String> _rotate(List<Player> players, String firstHolderId) {
    final start = players.indexWhere((p) => p.id == firstHolderId);
    if (start < 0) {
      throw StateError('jogador "$firstHolderId" nao esta na partida');
    }
    return List.unmodifiable([
      for (var i = 0; i < players.length; i++)
        players[(start + i) % players.length].id,
    ]);
  }
}
