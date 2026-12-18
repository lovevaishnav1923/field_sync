import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/connectivity_service.dart';
import '../data/visit_repository.dart';
import '../models/sync_status.dart';
import '../models/visit.dart';
import '../services/sync_service.dart';

class VisitsViewModel extends ChangeNotifier {
  VisitsViewModel(this._repository, this._sync) {
    _repository.addListener(_refresh);
    _sync.addListener(_refresh);
    _refresh();
  }

  final VisitRepository _repository;
  final SyncService _sync;
  Timer? _midnight;
  late DateTime today;
  late List<Visit> visits;
  late int unsyncedToday;
  late int outstanding;

  NetworkState get network => _sync.network;
  bool get isSyncing => _sync.isSyncing;
  bool get storageError => _sync.storageError;
  bool get canSync => _sync.canAttempt && !isSyncing && outstanding > 0;

  Future<void> retry() => _sync.sync(SyncTrigger.manual);

  void _refresh() {
    today = DateTime.now();
    visits = _repository.onDay(today);
    unsyncedToday = visits
        .where((visit) => visit.syncStatus != SyncStatus.synced)
        .length;
    outstanding = _repository.unsynced.length;
    _midnight?.cancel();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    _midnight = Timer(tomorrow.difference(today), _refresh);
    notifyListeners();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _repository.removeListener(_refresh);
    _sync.removeListener(_refresh);
    super.dispose();
  }
}
