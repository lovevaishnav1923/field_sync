import 'package:field_sync/app/app_router.dart';
import 'package:field_sync/app/app_theme.dart';
import 'package:field_sync/app/dependencies.dart';
import 'package:field_sync/core/services/connectivity_service.dart';
import 'package:field_sync/features/visits/models/sync_status.dart';
import 'package:field_sync/features/visits/models/visit.dart';
import 'package:field_sync/features/visits/models/visit_outcome.dart';
import 'package:field_sync/features/visits/services/sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class MemoryBox extends Fake implements Box<Map> {
  final records = <String, Map>{};
  bool writeFails = false;

  @override
  Iterable<Map> get values => records.values;

  @override
  Future<void> put(dynamic key, Map value) async {
    if (writeFails) throw HiveError('Storage unavailable');
    records[key as String] = value;
  }
}

void main() {
  testWidgets('manual sync covers an older backlog when today is empty', (
    tester,
  ) async {
    final box = MemoryBox();
    final now = DateTime.now().toUtc();
    box.records['older'] = Visit(
      id: 'older',
      shopName: 'Older shop',
      outcome: VisitOutcome.saleCompleted,
      note: 'Delivered',
      createdAt: now.subtract(const Duration(days: 2)),
      syncStatus: SyncStatus.failed,
      nextRetryAt: now.add(const Duration(hours: 1)),
      retryCount: 1,
    ).toMap();
    final services = configureDependencies(box);
    final router = createRouter(services);
    addTearDown(services.reset);
    addTearDown(router.dispose);
    await services<SyncService>().updateNetwork(NetworkState.online);
    await tester.pumpWidget(
      MaterialApp.router(theme: appTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
    expect(find.text('No visits yet'), findsOneWidget);
    expect(find.text('Older shop'), findsNothing);
    expect(find.text('1 unsynced from other days'), findsOneWidget);
    await tester.tap(find.text('Sync now'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(box.records['older']!['syncStatus'], 'synced');
    expect(find.text('Sync now'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'validate, preserve input on write failure, save offline, reconnect',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final box = MemoryBox();
      final services = configureDependencies(box);
      final sync = services<SyncService>();
      await sync.updateNetwork(NetworkState.offline);
      final router = createRouter(services);
      addTearDown(services.reset);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: appTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text('No visits yet'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);
      await tester.tap(find.text('Add visit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a shop name'), findsOneWidget);
      expect(find.text('Choose an outcome'), findsOneWidget);
      expect(find.text('Enter a visit note'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Central Market',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<VisitOutcome>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Interested').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).last,
        'Call on Monday.',
      );
      await tester.pumpAndSettle();

      box.writeFails = true;
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not save'), findsOneWidget);
      expect(find.text('Central Market'), findsOneWidget);
      expect(box.records, isEmpty);

      box.writeFails = false;
      await tester.ensureVisible(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(box.records.length, 1);
      expect(find.text('Central Market'), findsOneWidget);
      expect(find.text('Interested'), findsOneWidget);
      expect(find.text('Call on Monday.'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Sync now'), findsNothing);

      final recovery = sync.updateNetwork(NetworkState.online);
      await tester.pump(const Duration(seconds: 1));
      await recovery;
      await tester.pumpAndSettle();
      expect(find.text('Online'), findsOneWidget);
      expect(find.text('Synced'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
