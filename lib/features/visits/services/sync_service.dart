import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/connectivity_service.dart';
import '../data/visit_repository.dart';
import '../models/sync_status.dart';
import '../models/visit.dart';

// Higher-priority requests supersede weaker requests queued during a pass.
enum SyncTrigger { automatic, recovery, manual }

class SyncService extends ChangeNotifier {
  SyncService(
    this._repository,
    this._submit, {
    this.delays = const [
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
    ],
    this.timeout = const Duration(seconds: 5),
  });

  final VisitRepository _repository;
  final Future<void> Function(Visit) _submit;
  final List<Duration> delays;
  final Duration timeout;

  NetworkState _network = NetworkState.checking;
  NetworkState get network => _network;
  bool get canAttempt =>
      network == NetworkState.online || network == NetworkState.unknown;

  bool _running = false;
  bool get isSyncing => _running;
  final _writeFailures = <String>{};
  bool get storageError => _writeFailures.isNotEmpty;
  bool _disposed = false;
  Timer? _timer;
  SyncTrigger? _queued;

  Future<void> updateNetwork(NetworkState state) async {
    if (_disposed) return;
    _network = state;
    if (canAttempt) {
      await sync(SyncTrigger.recovery);
    } else {
      _timer?.cancel();
      notifyListeners();
    }
  }

  Future<void> sync([SyncTrigger trigger = SyncTrigger.automatic]) async {
    if (_disposed || !canAttempt) return;
    if (_running) {
      if (_queued == null || trigger.index > _queued!.index) {
        _queued = trigger;
      }
      return;
    }

    _running = true;
    _timer?.cancel();
    notifyListeners();
    try {
      var pass = trigger;
      while (canAttempt && !_disposed) {
        for (final visit in _repository.unsynced) {
          if (!canAttempt || _disposed) break;
          if (!_eligible(visit, pass)) continue;
          final updated = await _attempt(visit, pass);
          if (_disposed) return;
          try {
            await _repository.store(updated);
            _writeFailures.remove(visit.id);
          } catch (_) {
            // Keep the original committed record. Never spin on a failed write.
            _writeFailures.add(visit.id);
          }
        }
        if (_queued == null) break;
        pass = _queued!;
        _queued = null;
      }
    } finally {
      _running = false;
      _queued = null;
      if (!_disposed) {
        if (canAttempt) _scheduleRetry();
        notifyListeners();
      }
    }
  }

  bool _eligible(Visit visit, SyncTrigger trigger) {
    if (trigger == SyncTrigger.automatic && _writeFailures.contains(visit.id)) {
      return false;
    }
    if (visit.syncStatus == SyncStatus.pending ||
        trigger == SyncTrigger.manual) {
      return true;
    }
    final due = visit.nextRetryAt;
    // Only an explicit recovery event can restart an exhausted automatic cycle.
    if (due == null) return trigger == SyncTrigger.recovery;
    return !due.isAfter(DateTime.now());
  }

  Future<Visit> _attempt(Visit visit, SyncTrigger trigger) async {
    final started = DateTime.now().toUtc();
    try {
      await _submit(visit).timeout(timeout);
      return visit.withSync(
        status: SyncStatus.synced,
        attemptedAt: started,
        confirmedAt: DateTime.now().toUtc(),
      );
    } catch (error) {
      final reset = trigger == SyncTrigger.manual || visit.nextRetryAt == null;
      final failures = reset ? 1 : visit.retryCount + 1;
      final retryAt = failures <= delays.length
          ? DateTime.now().toUtc().add(delays[failures - 1])
          : null;
      return visit.withSync(
        status: SyncStatus.failed,
        attemptedAt: started,
        failures: failures,
        retryAt: retryAt,
        error: error is TimeoutException
            ? 'Sync timed out.'
            : 'Could not reach the service.',
      );
    }
  }

  // Keep one timer for the entire queue, including visits from older days.
  void _scheduleRetry() {
    DateTime? earliest;
    for (final visit in _repository.unsynced) {
      if (_writeFailures.contains(visit.id)) continue;
      final due = visit.nextRetryAt;
      if (due != null && (earliest == null || due.isBefore(earliest))) {
        earliest = due;
      }
    }
    if (earliest != null) {
      _timer = Timer(earliest.difference(DateTime.now()), sync);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
