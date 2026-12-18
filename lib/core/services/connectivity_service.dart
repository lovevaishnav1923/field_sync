import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

enum NetworkState { checking, online, offline, unknown }

class ConnectivityService {
  ConnectivityService(this._onChange);

  final void Function(NetworkState) _onChange;
  final _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  int _revision = 0;

  void start() {
    _subscription = _connectivity.onConnectivityChanged.listen(
      _update,
      onError: (_) => _update(null),
    );
    unawaited(refresh());
  }

  // A foreground check also triggers recovery if the network stayed online.
  Future<void> refresh() async {
    final revision = ++_revision;
    List<ConnectivityResult>? results;
    try {
      results = await _connectivity.checkConnectivity().timeout(
        const Duration(seconds: 3),
      );
    } on Exception {
      // Allow a remote attempt if the OS cannot report network state.
    }
    if (revision == _revision) _update(results);
  }

  void _update(List<ConnectivityResult>? results) {
    _revision++;
    if (results == null || results.isEmpty) {
      _onChange(NetworkState.unknown);
    } else {
      _onChange(
        results.contains(ConnectivityResult.none)
            ? NetworkState.offline
            : NetworkState.online,
      );
    }
  }

  void dispose() {
    _revision++;
    unawaited(_subscription?.cancel());
  }
}
