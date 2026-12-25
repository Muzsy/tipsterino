/// The server's answer to a submitted slip.
sealed class SubmitResult {
  const SubmitResult();

  /// Parses the answer of the `submit_ticket` database function.
  factory SubmitResult.fromMap(Map<String, dynamic> map) {
    if (map['status'] == 'accepted') {
      final ticket = map['ticket'] as Map<String, dynamic>;
      return SubmitAccepted(ticket['id'] as String);
    }
    return switch (map['reason']) {
      'tips_unavailable' => TipsUnavailable({
        for (final tip in map['tips'] as List<dynamic>)
          (tip as Map<String, dynamic>)['fixture_id'] as int:
              TipProblem.fromMap(tip),
      }),
      'insufficient_balance' => InsufficientBalance(map['balance'] as int),
      'stake_out_of_range' => StakeOutOfRange(
        min: map['min'] as int,
        max: map['max'] as int,
      ),
      'too_many_tips' => TooManyTips(map['limit'] as int),
      _ => const SubmitFailed(),
    };
  }
}

class SubmitAccepted extends SubmitResult {
  const SubmitAccepted(this.ticketId);

  final String ticketId;
}

/// No ticket was created.
sealed class SubmitRefused extends SubmitResult {
  const SubmitRefused();
}

class TipsUnavailable extends SubmitRefused {
  const TipsUnavailable(this.problems);

  /// By fixture id. Tips without a problem are left out.
  final Map<int, TipProblem> problems;

  bool get isOnlyOddsChange =>
      problems.values.every((problem) => problem is OddsChanged);
}

class InsufficientBalance extends SubmitRefused {
  const InsufficientBalance(this.balance);

  final int balance;
}

class StakeOutOfRange extends SubmitRefused {
  const StakeOutOfRange({required this.min, required this.max});

  final int min;
  final int max;
}

class TooManyTips extends SubmitRefused {
  const TooManyTips(this.limit);

  final int limit;
}

/// Refused for a reason the user cannot act on, such as an expired session.
class SubmitFailed extends SubmitRefused {
  const SubmitFailed();
}

sealed class TipProblem {
  const TipProblem();

  factory TipProblem.fromMap(Map<String, dynamic> map) =>
      switch (map['problem']) {
        'odds_changed' => OddsChanged((map['odds'] as num).toDouble()),
        'odds_stale' => const OddsStale(),
        _ => const TipClosed(),
      };
}

class TipClosed extends TipProblem {
  const TipClosed();
}

class OddsStale extends TipProblem {
  const OddsStale();
}

class OddsChanged extends TipProblem {
  const OddsChanged(this.newOdds);

  final double newOdds;
}
