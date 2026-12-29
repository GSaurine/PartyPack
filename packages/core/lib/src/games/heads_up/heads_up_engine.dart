import '../../models/player.dart';
import '../../models/word_deck.dart';
import '../../random/randomizer.dart';
import 'heads_up_config.dart';
import 'heads_up_state.dart';
import 'heads_up_turn.dart';

/// Transicoes de uma partida de Quem sou eu.
///
/// Como nos outros jogos, o engine nao guarda estado: recebe um [HeadsUpState] e
/// devolve o proximo. O cronometro nao mora aqui — quem conta o tempo e a
/// tela, e o fim do turno chega como uma chamada a [endTurn]. Isso mantem o
/// engine testavel sem `Timer` e sem `fakeAsync`.
class HeadsUpEngine {
  const HeadsUpEngine({required Randomizer random}) : _random = random;

  final Randomizer _random;

  HeadsUpReady start({
    required HeadsUpConfig config,
    required WordDeck deck,
  }) {
    final errors = config.validate();
    if (errors.isNotEmpty) {
      throw HeadsUpConfigException(errors);
    }
    if (deck.words.isEmpty) {
      throw ArgumentError.value(deck, 'deck', 'baralho vazio');
    }
    return HeadsUpReady(
      config: config,
      players: [for (final p in config.players) p.copyWith(score: 0)],
      turnIndex: 0,
      completedTurns: const [],
      usedWords: const {},
    );
  }

  /// Sorteia a fila do turno e comeca a valer.
  ///
  /// Palavras ja usadas na partida sao evitadas. Quando o baralho se esgota, o
  /// ciclo recomeca do zero em vez de o turno ficar sem palavras — e melhor
  /// repetir do que travar a brincadeira.
  HeadsUpPlaying beginTurn(HeadsUpReady state, {required WordDeck deck}) {
    var used = state.usedWords;
    var available = deck.words.where((w) => !used.contains(w)).toList();

    if (available.isEmpty) {
      used = const {};
      available = [...deck.words];
    }

    final queue = _random
        .shuffled(available)
        .take(state.config.maxWordsPerTurn)
        .toList(growable: false);

    return HeadsUpPlaying(
      config: state.config,
      players: state.players,
      turnIndex: state.turnIndex,
      completedTurns: state.completedTurns,
      usedWords: used,
      turn: HeadsUpTurn(
        index: state.turnIndex,
        playerId: state.currentPlayer.id,
        queue: queue,
      ),
    );
  }

  /// Registra a resposta da palavra na tela.
  ///
  /// Devolve [HeadsUpTurnReview] quando a fila acaba — o jogador zerou a
  /// categoria antes do tempo.
  HeadsUpState answer(HeadsUpPlaying state, WordOutcome outcome) {
    final word = state.turn.currentWord;
    if (word == null) {
      throw StateError('nao ha palavra na tela');
    }

    final turn = state.turn.answered(outcome);
    final used = {...state.usedWords, word};

    if (turn.isExhausted) {
      return _review(state, turn: turn, usedWords: used);
    }

    return HeadsUpPlaying(
      config: state.config,
      players: state.players,
      turnIndex: state.turnIndex,
      completedTurns: state.completedTurns,
      usedWords: used,
      turn: turn,
    );
  }

  /// Cronometro zerou. A palavra que estava na tela nao conta.
  HeadsUpTurnReview endTurn(HeadsUpPlaying state) =>
      _review(state, turn: state.turn, usedWords: state.usedWords);

  /// Corrige um acerto/passe lido errado pelo acelerometro.
  ///
  /// Existir esta correcao e o que torna o controle por inclinacao aceitavel:
  /// o sensor erra, e sem uma forma de desfazer a mesa perde a confianca no
  /// placar.
  HeadsUpTurnReview flipAttempt(HeadsUpTurnReview state, int attemptIndex) =>
      HeadsUpTurnReview(
        config: state.config,
        players: state.players,
        turnIndex: state.turnIndex,
        completedTurns: state.completedTurns,
        usedWords: state.usedWords,
        turn: state.turn.withAttemptFlipped(attemptIndex),
      );

  /// Fecha o turno, aplica os pontos e passa a vez — ou encerra a partida.
  ///
  /// Os pontos so entram no placar aqui, depois da revisao: assim corrigir um
  /// gesto na tela anterior nao exige desfazer pontuacao ja aplicada.
  HeadsUpState nextTurn(HeadsUpTurnReview state, {required WordDeck deck}) {
    final players = applyPointsTo(state.players, {
      state.turn.playerId: state.turnScore,
    });
    final completed = [...state.completedTurns, state.turn];

    if (state.isLastTurn) {
      return HeadsUpGameOver(
        config: state.config,
        players: players,
        turnIndex: state.turnIndex,
        completedTurns: completed,
        usedWords: state.usedWords,
      );
    }

    return HeadsUpReady(
      config: state.config,
      players: players,
      turnIndex: state.turnIndex + 1,
      completedTurns: completed,
      usedWords: state.usedWords,
    );
  }

  HeadsUpTurnReview _review(
    HeadsUpPlaying state, {
    required HeadsUpTurn turn,
    required Set<String> usedWords,
  }) =>
      HeadsUpTurnReview(
        config: state.config,
        players: state.players,
        turnIndex: state.turnIndex,
        completedTurns: state.completedTurns,
        usedWords: usedWords,
        turn: turn,
      );
}
