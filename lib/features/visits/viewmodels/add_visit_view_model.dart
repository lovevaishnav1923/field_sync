import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/visit_repository.dart';
import '../models/visit_outcome.dart';
import '../services/sync_service.dart';

class AddVisitViewModel extends ChangeNotifier {
  AddVisitViewModel(this._repository, this._sync);

  final VisitRepository _repository;
  final SyncService _sync;
  bool saving = false;
  String? error;
  bool _disposed = false;

  Future<bool> save(String shopName, VisitOutcome outcome, String note) async {
    if (saving) return false;
    saving = true;
    error = null;
    notifyListeners();
    try {
      await _repository.add(shopName: shopName, outcome: outcome, note: note);
    } catch (_) {
      saving = false;
      error =
          'Could not save on this device. Check available space and try again.';
      if (!_disposed) notifyListeners();
      return false;
    }
    unawaited(_sync.sync());
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
