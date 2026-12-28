class SyncRecord {
  final String id;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String syncState; // pending | synced | conflict

  const SyncRecord({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    this.syncState = 'synced',
  });
}

class SyncEngine {
  SyncEngine._();

  /// Last-Write-Wins (LWW) conflict resolution using UTC `updatedAt`.
  /// Preserves local unsynced (`pending`) edits if newer or equal.
  static SyncRecord resolveLww({
    required SyncRecord local,
    required SyncRecord remote,
  }) {
    if (local.syncState == 'pending' &&
        !remote.updatedAt.toUtc().isAfter(local.updatedAt.toUtc())) {
      return local;
    }
    return remote.updatedAt.toUtc().isAfter(local.updatedAt.toUtc())
        ? remote
        : local;
  }
}
