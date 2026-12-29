import 'package:meta/meta.dart';

/// O veredito da mesa sobre uma resposta.
///
/// O app nao valida texto: quem julga e a mesa, em voz alta, como no jogo de
/// papel. O que o app faz e conduzir a conferencia e somar direito.
enum AnswerStatus {
  /// Vale e ninguem mais escreveu igual.
  valid,

  /// Vale, mas outra pessoa escreveu a mesma coisa.
  duplicate,

  /// Nao vale, ou ficou em branco.
  invalid,
}

/// Uma rodada de Stop: uma letra, N categorias e um veredito por resposta.
@immutable
class StopRound {
  const StopRound({
    required this.index,
    required this.letter,
    required this.categories,
    this.judgments = const {},
  });

  final int index;

  /// A letra sorteada, sempre maiuscula.
  final String letter;

  final List<String> categories;

  /// categoria -> (jogador -> veredito). Preenchido aos poucos na conferencia.
  final Map<String, Map<String, AnswerStatus>> judgments;

  AnswerStatus? statusFor(String category, String playerId) =>
      judgments[category]?[playerId];

  /// Todas as categorias julgadas para todos os jogadores.
  bool isFullyJudged(int playerCount) {
    for (final category in categories) {
      final byPlayer = judgments[category];
      if (byPlayer == null || byPlayer.length < playerCount) return false;
    }
    return true;
  }

  StopRound withJudgment({
    required String category,
    required String playerId,
    required AnswerStatus status,
  }) =>
      StopRound(
        index: index,
        letter: letter,
        categories: categories,
        judgments: {
          ...judgments,
          category: {...?judgments[category], playerId: status},
        },
      );

  @override
  String toString() =>
      'StopRound(#$index, "$letter", ${categories.length} categorias)';
}
