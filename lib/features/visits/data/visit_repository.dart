import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/sync_status.dart';
import '../models/visit.dart';
import '../models/visit_outcome.dart';

class VisitRepository extends ChangeNotifier {
  VisitRepository(this._box) {
    for (final record in _box.values) {
      final visit = Visit.fromMap(record);
      _visits[visit.id] = visit;
    }
  }

  final Box<Map> _box;

  // Hive exposes in-flight writes. Only publish the committed snapshot.
  final _visits = <String, Visit>{};

  List<Visit> onDay(DateTime day) {
    final local = day.toLocal();
    return _visits.values.where((visit) {
      final date = visit.createdAt.toLocal();
      return date.year == local.year &&
          date.month == local.month &&
          date.day == local.day;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<Visit> get unsynced => _visits.values
      .where((visit) => visit.syncStatus != SyncStatus.synced)
      .toList();

  Future<void> add({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) => store(
    Visit(
      id: const Uuid().v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: DateTime.now().toUtc(),
    ),
  );

  Future<void> store(Visit visit) async {
    await _box.put(visit.id, visit.toMap());
    _visits[visit.id] = visit;
    notifyListeners();
  }
}
