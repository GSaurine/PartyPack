import '../../models/player.dart';
import '../../models/word_deck.dart';
import '../../random/randomizer.dart';
import 'stop_config.dart';
import 'stop_round.dart';
import 'stop_scoring.dart';
import 'stop_state.dart';

/// Transicoes de uma partida de Stop / Adedonha.
///
/// O engine nao guarda estado nem conta tempo: o cronometro e da tela e chega
/// aqui como [timeUp], exatamente como o "Parou!" chega como [callStop]. Os
/// dois gatilhos levam ao mesmo lugar.
///
/// O app tambem nao valida resposta nenhuma — quem julga e a mesa. O engine
/// so conduz a conferencia na ordem certa e soma no fim.
class StopEngine {
  const StopEngine({required Randomizer random}) : _random = random;

  final Randomizer _random;

  /// Letras que quase nao rendem palavra em pt-BR. Deixar de fora e mais
  /// divertido do que ver a mesa inteira zerar a rodada.
  static const Set<String> excludedLetters = {'K', 'W', 'Y'};

  /// O alfabeto sorteavel, ja sem [excludedLetters].
  static final List<String> alphabet = List.unmodifiable([
    for (var code = 'A'.codeUnitAt(0); code <= 'Z'.codeUnitAt(0); code++)
      if (!excludedLetters.contains(String.fromCharCode(code)))
        String.fromCharCode(code),
  ]);

  StopReady start({required StopConfig config, required WordDeck deck}) {
    final errors = config.validate();
    if (errors.isNotEmpty) {
      throw StopConfigException(errors);
    }
    if (deck.words.isEmpty) {
      throw ArgumentError.value(deck, 'deck', 'baralho sem categorias');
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
      usedLetters: const {},
      usedCategories: const {},
    );
  }

  /// Solta o cronometro.
  StopPlaying startRound(StopReady state) => StopPlaying(
        config: state.config,
        players: state.players,
        round: state.round,
        usedLetters: state.usedLetters,
        usedCategories: state.usedCategories,
      );

  /// Alguem gritou "Parou!" antes do tempo.
  StopTallying callStop(StopPlaying state) => _tallying(state);

  /// O cronometro zerou sozinho. Mesmo destino do [callStop].
  StopTallying timeUp(StopPlaying state) => _tallying(state);

  /// Registra o veredito da resposta corrente e avanca a conferencia.
  ///
  /// Exige o [playerId] da vez: passar o celular para a pessoa errada no
  /// meio da conferencia nao pode virar ponto no jogador errado.
  StopState judge(
    StopTallying state, {
    required String playerId,
    required AnswerStatus status,
  }) {
    if (state.currentPlayer.id != playerId) {
      throw StateError(
        'e a vez de ${state.currentPlayer.id}, nao de $playerId',
      );
    }

    final round = state.round.withJudgment(
      category: state.currentCategory,
      playerId: playerId,
      status: status,
    );

    final nextPlayer = state.playerIndex + 1;
    if (nextPlayer < state.players.length) {
      return _advance(state, round, state.categoryIndex, nextPlayer);
    }

    final nextCategory = state.categoryIndex + 1;
    if (nextCategory < round.categories.length) {
      return _advance(state, round, nextCategory, 0);
    }

    final points = StopScoring.pointsFor(round, state.config);
    return StopRoundResult(
      config: state.config,
      players: StopScoring.applyPoints(state.players, points),
      round: round,
      usedLetters: state.usedLetters,
      usedCategories: state.usedCategories,
      points: points,
    );
  }

  /// Proxima rodada, ou fim de jogo.
  StopState nextRound(StopRoundResult state, {required WordDeck deck}) {
    final nextIndex = state.round.index + 1;
    if (nextIndex >= state.config.roundsToPlay) {
      return StopGameOver(
        config: state.config,
        players: state.players,
        round: state.round,
        usedLetters: state.usedLetters,
        usedCategories: state.usedCategories,
        roundsPlayed: state.config.roundsToPlay,
      );
    }
    return _ready(
      config: state.config,
      players: state.players,
      deck: deck,
      index: nextIndex,
      usedLetters: state.usedLetters,
      usedCategories: state.usedCategories,
    );
  }

  StopTallying _tallying(StopPlaying state) => StopTallying(
        config: state.config,
        players: state.players,
        round: state.round,
        usedLetters: state.usedLetters,
        usedCategories: state.usedCategories,
        categoryIndex: 0,
        playerIndex: 0,
      );

  StopTallying _advance(
    StopTallying state,
    StopRound round,
    int categoryIndex,
    int playerIndex,
  ) =>
      StopTallying(
        config: state.config,
        players: state.players,
        round: round,
        usedLetters: state.usedLetters,
        usedCategories: state.usedCategories,
        categoryIndex: categoryIndex,
        playerIndex: playerIndex,
      );

  StopReady _ready({
    required StopConfig config,
    required List<Player> players,
    required WordDeck deck,
    required int index,
    required Set<String> usedLetters,
    required Set<String> usedCategories,
  }) {
    final letter = _draw(alphabet, usedLetters, 1);
    final categories = _draw(
      deck.words,
      usedCategories,
      config.categoriesPerRound,
    );

    return StopReady(
      config: config,
      players: players,
      round: StopRound(
        index: index,
        letter: letter.picked.single,
        categories: List.unmodifiable(categories.picked),
      ),
      usedLetters: letter.used,
      usedCategories: categories.used,
    );
  }

  /// Sorteia [count] itens sem repetir os de [used].
  ///
  /// Quando o pool se esgota, o ciclo recomeca — mesmo compromisso do
  /// `usedWords` do Quem sou eu: repetir e melhor do que ficar sem conteudo.
  _Draw _draw(List<String> pool, Set<String> used, int count) {
    final wanted = count > pool.length ? pool.length : count;
    final picked = <String>[];
    var carried = used;

    while (picked.length < wanted) {
      var available = [
        for (final item in pool)
          if (!carried.contains(item) && !picked.contains(item)) item,
      ];
      if (available.isEmpty) {
        carried = {...picked};
        available = [
          for (final item in pool)
            if (!picked.contains(item)) item,
        ];
      }
      picked.add(_random.pick(available));
      carried = {...carried, picked.last};
    }

    return _Draw(picked, carried);
  }
}

/// Resultado de um sorteio: o que saiu e o conjunto de usados atualizado.
class _Draw {
  const _Draw(this.picked, this.used);

  final List<String> picked;
  final Set<String> used;
}
