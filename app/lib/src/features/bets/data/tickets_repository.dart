import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/bet_slip.dart';
import '../domain/submit_result.dart';
import '../domain/ticket.dart';

abstract class TicketsRepository {
  /// Submits the slip under its pending request id.
  ///
  /// Throws when it is unknown whether the ticket was created. Repeating the
  /// call with the same slip is safe and gives the final answer.
  Future<SubmitResult> submit(BetSlip slip);

  /// One page of the user's tickets, starting after the last loaded one.
  Future<List<Ticket>> fetchPage({
    required bool settled,
    required int limit,
    Ticket? after,
  });

  /// Null when the user has no such ticket.
  Future<Ticket?> fetch(String id);
}

class SupabaseTicketsRepository implements TicketsRepository {
  const SupabaseTicketsRepository(this._client);

  static const _submitTimeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<SubmitResult> submit(BetSlip slip) async {
    try {
      final answer = await _client
          .rpc<Map<String, dynamic>>(
            'submit_ticket',
            params: {
              'p_request_id': slip.pendingRequestId,
              'p_stake': slip.stake,
              'p_tips': [
                for (final pick in slip.picks.values)
                  {
                    'fixture_id': pick.fixtureId,
                    'outcome': pick.outcome.name,
                    'odds': pick.odds,
                  },
              ],
            },
          )
          .timeout(_submitTimeout);
      return SubmitResult.fromMap(answer);
    } on PostgrestException catch (error) {
      if (isDatabaseRefusal(error.code)) return const SubmitFailed();
      rethrow;
    }
  }

  @override
  Future<List<Ticket>> fetchPage({
    required bool settled,
    required int limit,
    Ticket? after,
  }) async {
    final afterAt = settled ? after?.settledAt : after?.nextKickoffAt;
    final rows = await _client.rpc<List<dynamic>>(
      'list_tickets',
      params: {
        'p_settled': settled,
        'p_limit': limit,
        'p_after_at': afterAt?.toUtc().toIso8601String(),
        'p_after_id': after?.id,
      },
    );
    return [
      for (final row in rows) Ticket.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<Ticket?> fetch(String id) async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'get_ticket',
      params: {'p_ticket_id': id},
    );
    return row == null ? null : Ticket.fromMap(row);
  }
}

/// Whether the error code means that the database rolled the call back. A plain
/// HTTP status from a gateway, or a connection lost inside the server (08, 57P),
/// leaves the outcome open.
bool isDatabaseRefusal(String? code) =>
    code != null &&
    RegExp(r'^(PGRST\d+|(?!08|57P)[0-9A-Z]{5})$').hasMatch(code);
