import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/signalos/data/signalos_client.dart';
import 'package:memento/features/signalos/domain/entities/signalos_models.dart';

class SignalOsRepository {
  final DatabaseHelper _dbHelper;
  final SignalOsClient _client;
  final Uuid _uuid;

  SignalOsRepository({
    DatabaseHelper? dbHelper,
    SignalOsClient? client,
    Uuid? uuid,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _client = client ?? SignalOsClient(),
        _uuid = uuid ?? const Uuid();

  Future<List<SignalOsLead>> getCachedLeads(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'signalos_leads_cache',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(SignalOsLead.fromMap).toList();
  }

  Future<List<SignalOsProposal>> getCachedProposals(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'signalos_proposals_cache',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(SignalOsProposal.fromMap).toList();
  }

  Future<int> getPendingOutboxCount(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'signalos_outbox',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    return rows.length;
  }

  /// Enqueues a proposal action (approve / hold / reject) into `signalos_outbox`
  /// with a deterministic UUID `idempotency_key` and updates local cache optimistically.
  Future<String> enqueueProposalAction({
    required String userId,
    required SignalOsProposal proposal,
    required String action,
    String? editedSubject,
    String? editedBody,
  }) async {
    final db = await _dbHelper.database;
    final idempotencyKey = _uuid.v4();
    final now = DateTime.now();

    final updated = proposal.copyWith(
      subject: editedSubject ?? proposal.subject,
      body: editedBody ?? proposal.body,
      status: action,
      updatedAt: now,
    );

    await db.update(
      'signalos_proposals_cache',
      updated.toMap(),
      where: 'id = ? AND userId = ?',
      whereArgs: [proposal.id, userId],
    );

    await db.insert('signalos_outbox', {
      'idempotency_key': idempotencyKey,
      'userId': userId,
      'endpoint': '/api/mobile/proposals/${proposal.id}/$action',
      'payload_json': jsonEncode({
        'proposal_id': proposal.id,
        'action': action,
        'subject': updated.subject,
        'body': updated.body,
      }),
      'attempts': 0,
      'created_at': now.millisecondsSinceEpoch,
    });

    // Best-effort immediate flush; if offline, remains queued in outbox.
    await flushOutbox(userId);
    return idempotencyKey;
  }

  /// Flushes pending outbox items to SignalOS. Failed items remain in `signalos_outbox`.
  Future<int> flushOutbox(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'signalos_outbox',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );

    int flushed = 0;
    for (final row in rows) {
      final key = row['idempotency_key'] as String;
      final endpoint = row['endpoint'] as String;
      final payloadJson = row['payload_json'] as String;
      final attempts = (row['attempts'] as int?) ?? 0;

      try {
        final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
        await _client.postWithIdempotency(
          endpoint: endpoint,
          payload: payload,
          idempotencyKey: key,
        );
        await db.delete(
          'signalos_outbox',
          where: 'idempotency_key = ?',
          whereArgs: [key],
        );
        flushed++;
      } catch (_) {
        await db.update(
          'signalos_outbox',
          {'attempts': attempts + 1},
          where: 'idempotency_key = ?',
          whereArgs: [key],
        );
      }
    }
    return flushed;
  }

  Future<SignalOsPulse> fetchPulseWithFallback(String userId) async {
    try {
      await flushOutbox(userId);
      return await _client.fetchPulse();
    } catch (_) {
      final proposals = await getCachedProposals(userId);
      final pending = proposals.where((p) => p.status == 'pending').length;
      return SignalOsPulse(
        pendingApprovals: pending,
        isOffline: true,
      );
    }
  }
}
