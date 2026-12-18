import '../models/visit.dart';

enum RemoteMode { success, failOnce, alwaysFail, timeout }

class FakeRemoteDataSource {
  FakeRemoteDataSource({
    this.mode = RemoteMode.success,
    this.latency = const Duration(milliseconds: 650),
  });

  final RemoteMode mode;
  final Duration latency;
  final _attempted = <String>{};
  final _accepted = <String, Visit>{};

  int get acceptedCount => _accepted.length;

  Future<void> submit(Visit visit) async {
    await Future<void>.delayed(latency);
    if (mode == RemoteMode.alwaysFail ||
        (mode == RemoteMode.failOnce && _attempted.add(visit.id))) {
      throw const RemoteException();
    }
    if (mode == RemoteMode.timeout) {
      // The server accepted the visit, but its acknowledgement is late.
      _accepted[visit.id] = visit;
      await Future<void>.delayed(const Duration(seconds: 10));
      return;
    }
    _accepted[visit.id] = visit;
  }
}

class RemoteException implements Exception {
  const RemoteException();
}
