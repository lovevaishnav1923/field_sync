import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

import '../core/services/connectivity_service.dart';
import '../features/visits/data/fake_remote_data_source.dart';
import '../features/visits/data/visit_repository.dart';
import '../features/visits/services/sync_service.dart';
import '../features/visits/viewmodels/add_visit_view_model.dart';
import '../features/visits/viewmodels/visits_view_model.dart';

GetIt configureDependencies(Box<Map> box) {
  final services = GetIt.asNewInstance();
  const mode = String.fromEnvironment('SYNC_MODE', defaultValue: 'success');
  final remote = FakeRemoteDataSource(
    mode: RemoteMode.values.asNameMap()[mode] ?? RemoteMode.success,
  );
  final repository = VisitRepository(box);
  final sync = SyncService(repository, remote.submit);

  services
    ..registerSingleton(repository, dispose: (repo) => repo.dispose())
    ..registerSingleton(sync, dispose: (service) => service.dispose())
    ..registerSingleton(
      ConnectivityService(sync.updateNetwork),
      dispose: (monitor) => monitor.dispose(),
    )
    ..registerFactory(() => VisitsViewModel(repository, sync))
    ..registerFactory(() => AddVisitViewModel(repository, sync));

  return services;
}
