import 'dart:async';
import 'dart:io';

import 'package:field_sync/core/services/connectivity_service.dart';
import 'package:field_sync/features/visits/data/fake_remote_data_source.dart';
import 'package:field_sync/features/visits/data/visit_repository.dart';
import 'package:field_sync/features/visits/models/sync_status.dart';
import 'package:field_sync/features/visits/models/visit.dart';
import 'package:field_sync/features/visits/models/visit_outcome.dart';
import 'package:field_sync/features/visits/services/sync_service.dart';
import 'package:field_sync/features/visits/viewmodels/add_visit_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory directory;
  late Box<Map> box;
  late VisitRepository repo;
  late SyncService sync;
  late FakeRemoteDataSource remote;

  Future<void> open() async {
    box = await Hive.openBox<Map>('visits', path: directory.path);
    repo = VisitRepository(box);
  }

  Future<void> addShop([String shop = '  Market  ']) => repo.add(
    shopName: shop,
    outcome: VisitOutcome.followUpRequired,
    note: '  Call tomorrow.  ',
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('field_sync_test_');
    await open();
    remote = FakeRemoteDataSource(latency: Duration.zero);
    sync = SyncService(repo, remote.submit);
  });

  tearDown(() async {
    sync.dispose();
    repo.dispose();
    await box.close();
    await directory.delete(recursive: true);
  });

  test('offline save survives a restart and syncs once on startup', () async {
    await sync.updateNetwork(NetworkState.offline);
    await addShop();
    await sync.sync(SyncTrigger.manual);
    final pending = repo.unsynced.single;
    expect(pending.syncStatus, SyncStatus.pending);
    expect(pending.retryCount, 0);
    expect(remote.acceptedCount, 0);
    sync.dispose();
    repo.dispose();
    await box.close();

    await open();
    final restored = repo.unsynced.single;
    expect(restored.toMap(), pending.toMap());
    expect(restored.shopName, 'Market');
    expect(restored.note, 'Call tomorrow.');
    var submissions = 0;
    sync = SyncService(repo, (visit) async {
      submissions++;
      expect(visit.id, pending.id);
      await remote.submit(visit);
    });
    await sync.updateNetwork(NetworkState.online);
    await sync.sync(SyncTrigger.manual);
    expect(submissions, 1);
    expect(repo.unsynced, isEmpty);
    final stored = Visit.fromMap(box.get(pending.id)!);
    expect(stored.syncStatus, SyncStatus.synced);
    expect(stored.syncedAt, isNotNull);
    expect(stored.lastError, isNull);
  });

  test(
    'failure metadata survives a restart and manual retry keeps the same ID',
    () async {
      remote = FakeRemoteDataSource(
        mode: RemoteMode.failOnce,
        latency: Duration.zero,
      );
      sync.dispose();
      sync = SyncService(
        repo,
        remote.submit,
        delays: [const Duration(hours: 1)],
      );
      await addShop();
      final original = repo.unsynced.single;
      await sync.updateNetwork(NetworkState.online);
      final failed = repo.unsynced.single;
      expect(failed.syncStatus, SyncStatus.failed);
      expect(failed.retryCount, 1);
      expect(failed.lastAttemptAt, isNotNull);
      expect(failed.lastError, isNotNull);
      expect(failed.nextRetryAt, isNotNull);
      expect(failed.syncedAt, isNull);
      expect(failed.id, original.id);
      expect(failed.note, original.note);
      sync.dispose();
      repo.dispose();
      await box.close();

      await open();
      sync = SyncService(repo, remote.submit);
      await sync.updateNetwork(NetworkState.online);
      expect(repo.unsynced.single.toMap(), failed.toMap());
      await sync.sync(SyncTrigger.manual);
      expect(repo.unsynced, isEmpty);
      final success = Visit.fromMap(box.get(original.id)!);
      expect(success.syncStatus, SyncStatus.synced);
      expect(success.retryCount, 0);
      expect(success.nextRetryAt, isNull);
      expect(success.lastError, isNull);
      expect(box.length, 1);
    },
  );

  test('automatic retry succeeds after a temporary remote failure', () async {
    remote = FakeRemoteDataSource(
      mode: RemoteMode.failOnce,
      latency: Duration.zero,
    );
    sync.dispose();
    sync = SyncService(repo, remote.submit, delays: [Duration.zero]);
    await addShop();
    final done = Completer<void>();
    repo.addListener(() {
      if (repo.unsynced.isEmpty) done.complete();
    });
    await sync.updateNetwork(NetworkState.online);
    await done.future.timeout(const Duration(seconds: 3));
    expect(remote.acceptedCount, 1);
    expect(box.length, 1);
  });

  test('automatic retries stop after four failures and reconnect starts a new cycle', () async {
    await addShop();
    var attempts = 0;
    final exhausted = Completer<void>();
    sync.dispose();
    sync = SyncService(repo, (visit) async {
      attempts++;
      if (attempts <= 4) throw const RemoteException();
    }, delays: List.filled(3, Duration.zero));
    repo.addListener(() {
      if (repo.unsynced.firstOrNull?.retryCount == 4) exhausted.complete();
    });
    await sync.updateNetwork(NetworkState.online);
    await exhausted.future.timeout(const Duration(seconds: 3));
    await sync.sync();
    expect(attempts, 4);
    expect(repo.unsynced.single.nextRetryAt, isNull);
    expect(repo.unsynced.single.syncStatus, SyncStatus.failed);
    await sync.updateNetwork(NetworkState.offline);
    await sync.updateNetwork(NetworkState.online);
    expect(attempts, 5);
    expect(repo.unsynced, isEmpty);
  });

  test(
    'today uses local midnight and old failures do not block later visits',
    () async {
      final midnight = DateTime(2026, 12, 18);
      for (final minutes in [-1, 0, 10]) {
        await repo.store(
          Visit(
            id: '$minutes',
            shopName: 'Shop $minutes',
            outcome: VisitOutcome.interested,
            note: 'Sample',
            createdAt: midnight.add(Duration(minutes: minutes)).toUtc(),
          ),
        );
      }
      expect(repo.onDay(midnight).map((v) => v.id), ['10', '0']);
      sync.dispose();
      sync = SyncService(repo, (visit) async {
        if (visit.id == '-1') throw const RemoteException();
        await remote.submit(visit);
      });
      await sync.updateNetwork(NetworkState.online);
      expect(remote.acceptedCount, 2);
      expect(repo.unsynced.single.id, '-1');
      expect(repo.unsynced.single.syncStatus, SyncStatus.failed);
      expect(box.length, 3);
    },
  );

  test('local save returns before confirmation and concurrent triggers queue one more pass', () async {
    final gate = Completer<void>();
    final finished = Completer<void>();
    final submitted = <String>[];
    sync.dispose();
    sync = SyncService(repo, (visit) async {
      submitted.add(visit.shopName);
      await gate.future;
    });
    await sync.updateNetwork(NetworkState.online);
    sync.addListener(() {
      if (!sync.isSyncing && !finished.isCompleted) finished.complete();
    });
    final vm = AddVisitViewModel(repo, sync);
    addTearDown(vm.dispose);
    expect(await vm.save('First', VisitOutcome.interested, 'Details'), isTrue);
    expect(repo.unsynced.single.syncStatus, SyncStatus.pending);
    expect(box.length, 1);
    await addShop('Second');
    await sync.sync();
    await sync.sync(SyncTrigger.manual);
    expect(submitted, ['First']);
    gate.complete();
    await finished.future.timeout(const Duration(seconds: 3));
    expect(submitted, ['First', 'Second']);
    expect(repo.unsynced, isEmpty);
  });

  test(
    'timeout never counts as acknowledgement and duplicate IDs are upserted',
    () async {
      await addShop();
      final original = repo.unsynced.single;
      final lostResponse = Completer<void>();
      sync.dispose();
      sync = SyncService(
        repo,
        (visit) async {
          await remote.submit(visit);
          await lostResponse.future;
        },
        timeout: const Duration(milliseconds: 50),
        delays: [],
      );
      await sync.updateNetwork(NetworkState.online);
      expect(repo.unsynced.single.lastError, 'Sync timed out.');
      lostResponse.complete();
      await remote.submit(original);
      expect(remote.acceptedCount, 1);
      expect(repo.unsynced.single.syncedAt, isNull);
    },
  );

  test(
    'a status write failure retains the pending visit for recovery',
    () async {
      await addShop();
      final id = repo.unsynced.single.id;
      await box.close();
      await sync.updateNetwork(NetworkState.online);
      expect(sync.storageError, isTrue);
      expect(repo.unsynced.single.id, id);
      expect(repo.unsynced.single.syncStatus, SyncStatus.pending);
      sync.dispose();
      repo.dispose();
      await open();
      sync = SyncService(repo, remote.submit);
      await sync.updateNetwork(NetworkState.online);
      expect(repo.unsynced, isEmpty);
      expect(remote.acceptedCount, 1);
    },
  );
}
