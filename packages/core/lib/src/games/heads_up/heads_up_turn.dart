import 'package:meta/meta.dart';

import 'heads_up_config.dart';

enum WordOutcome { correct, passed }

@immutable
class WordAttempt {
  const WordAttempt({required this.word, required this.outcome});

  final String word;
  final WordOutcome outcome;

  bool get isCorrect => outcome == WordOutcome.correct;

  /// Inverte acerto <-> passe. E o que a tela de revisao usa para corrigir um
  /// gesto que o acelerometro leu errado.
  WordAttempt flipped() => WordAttempt(
        word: word,
        outcome: isCorrect ? WordOutcome.passed : WordOutcome.correct,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WordAttempt && other.word == word && other.outcome == outcome;

  @override
  int get hashCode => Object.hash(word, outcome);

  @override
  String toString() => 'WordAttempt($word, ${outcome.name})';
}

/// Um turno: um jogador, uma fila de palavras e o que aconteceu com cada uma.
@immutable
class HeadsUpTurn {
  const HeadsUpTurn({
    required this.index,
    required this.playerId,
    required this.queue,
    this.attempts = const [],
  });

  /// Ordem global do turno na partida (0-based).
  final int index;

  final String playerId;

  /// Palavras ainda nao respondidas. A primeira e a que esta na tela.
  final List<String> queue;

  final List<WordAttempt> attempts;

  String? get currentWord => queue.isEmpty ? null : queue.first;

  /// Fila esgotada: o jogador zerou o baralho antes do tempo acabar.
  bool get isExhausted => queue.isEmpty;

  int get correctCount => attempts.where((a) => a.isCorrect).length;

  int get passedCount => attempts.length - correctCount;

  int scoreFor(HeadsUpConfig config) =>
      correctCount - (config.passCostsPoint ? passedCount : 0);

  /// Responde a palavra atual e avanca a fila.
  HeadsUpTurn answered(WordOutcome outcome) {
    final word = currentWord;
    if (word == null) {
      throw StateError('nao ha palavra na tela para responder');
    }
    return HeadsUpTurn(
      index: index,
      playerId: playerId,
      queue: queue.sublist(1),
      attempts: [...attempts, WordAttempt(word: word, outcome: outcome)],
    );
  }

  /// Corrige uma resposta ja registrada.
  HeadsUpTurn withAttemptFlipped(int attemptIndex) {
    if (attemptIndex < 0 || attemptIndex >= attempts.length) {
      throw RangeError.index(attemptIndex, attempts, 'attemptIndex');
    }
    return HeadsUpTurn(
      index: index,
      playerId: playerId,
      queue: queue,
      attempts: [
        for (var i = 0; i < attempts.length; i++)
          if (i == attemptIndex) attempts[i].flipped() else attempts[i],
      ],
    );
  }

  @override
  String toString() => 'HeadsUpTurn(#$index, $playerId, '
      '$correctCount acertos, $passedCount passes)';
}
