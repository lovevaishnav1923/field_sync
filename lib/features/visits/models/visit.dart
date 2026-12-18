import 'sync_status.dart';
import 'visit_outcome.dart';

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
    this.lastAttemptAt,
    this.nextRetryAt,
    this.syncedAt,
    this.lastError,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final int retryCount;
  final DateTime? lastAttemptAt;
  final DateTime? nextRetryAt;
  final DateTime? syncedAt;
  final String? lastError;

  // Replace all sync metadata together so a success clears any stale failure.
  Visit withSync({
    required SyncStatus status,
    required DateTime attemptedAt,
    int failures = 0,
    DateTime? retryAt,
    DateTime? confirmedAt,
    String? error,
  }) => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    syncStatus: status,
    retryCount: failures,
    lastAttemptAt: attemptedAt,
    nextRetryAt: retryAt,
    syncedAt: confirmedAt,
    lastError: error,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'shopName': shopName,
    'outcome': outcome.name,
    'note': note,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'syncStatus': syncStatus.name,
    'retryCount': retryCount,
    'lastAttemptAt': lastAttemptAt?.toUtc().toIso8601String(),
    'nextRetryAt': nextRetryAt?.toUtc().toIso8601String(),
    'syncedAt': syncedAt?.toUtc().toIso8601String(),
    'lastError': lastError,
  };

  factory Visit.fromMap(Map<dynamic, dynamic> data) {
    DateTime? timestamp(String key) =>
        data[key] == null ? null : DateTime.parse(data[key] as String).toUtc();

    return Visit(
      id: data['id'] as String,
      shopName: data['shopName'] as String,
      outcome: VisitOutcome.values.byName(data['outcome'] as String),
      note: data['note'] as String,
      createdAt: timestamp('createdAt')!,
      syncStatus: SyncStatus.values.byName(data['syncStatus'] as String),
      retryCount: data['retryCount'] as int,
      lastAttemptAt: timestamp('lastAttemptAt'),
      nextRetryAt: timestamp('nextRetryAt'),
      syncedAt: timestamp('syncedAt'),
      lastError: data['lastError'] as String?,
    );
  }
}
